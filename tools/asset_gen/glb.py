"""Minimal glTF 2.0 binary (.glb) writer: node hierarchy, multi-material meshes,
POSITION / NORMAL / COLOR_0 (baked AO) / indices."""
from __future__ import annotations

import json
import struct
import numpy as np


class GlbBuilder:
    def __init__(self, materials):
        """materials: {name: dict(color=(r,g,b[,a]), rough=.5, metal=0.)}"""
        self.materials = materials
        self.mat_index = {}
        self.gltf = {"asset": {"version": "2.0", "generator": "loosenuts-sdfkit"},
                     "scenes": [{"nodes": []}], "scene": 0, "nodes": [], "meshes": [],
                     "materials": [], "accessors": [], "bufferViews": [], "buffers": []}
        self.bin = bytearray()
        self.node_index = {}

    # ------------------------------------------------------------ internals
    def _material(self, name):
        if name in self.mat_index:
            return self.mat_index[name]
        spec = self.materials.get(name, {})
        c = list(spec.get("color", (0.8, 0.8, 0.8)))
        if len(c) == 3:
            c.append(1.0)
        mat = {"name": name, "pbrMetallicRoughness": {
            "baseColorFactor": [float(x) for x in c],
            "metallicFactor": float(spec.get("metal", 0.0)),
            "roughnessFactor": float(spec.get("rough", 0.6))}}
        if c[3] < 1.0:
            mat["alphaMode"] = "BLEND"
        self.gltf["materials"].append(mat)
        self.mat_index[name] = len(self.gltf["materials"]) - 1
        return self.mat_index[name]

    def _view(self, data: bytes, target):
        while len(self.bin) % 4:
            self.bin.append(0)
        off = len(self.bin)
        self.bin += data
        v = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
        if target:
            v["target"] = target
        self.gltf["bufferViews"].append(v)
        return len(self.gltf["bufferViews"]) - 1

    def _accessor(self, arr, comp_type, typ, target, minmax=False):
        view = self._view(arr.tobytes(), target)
        acc = {"bufferView": view, "componentType": comp_type, "count": int(arr.shape[0]), "type": typ}
        if minmax:
            acc["min"] = [float(x) for x in arr.min(0)]
            acc["max"] = [float(x) for x in arr.max(0)]
        self.gltf["accessors"].append(acc)
        return len(self.gltf["accessors"]) - 1

    # ------------------------------------------------------------ public
    def add_node(self, name, meshdata=None, pivot=(0, 0, 0), parent=None, parent_pivot=None):
        """meshdata: {material: (verts_world, normals, ao, faces)}; vertices are
        stored relative to `pivot`.  Node translation = pivot - parent's pivot."""
        pivot = np.asarray(pivot, dtype=np.float32)
        node = {"name": name}
        ppiv = np.zeros(3, np.float32) if parent_pivot is None else np.asarray(parent_pivot, np.float32)
        t = pivot - ppiv
        if np.any(np.abs(t) > 1e-7):
            node["translation"] = [float(x) for x in t]
        if meshdata:
            prims = []
            for mname, (v, n, ao, f) in meshdata.items():
                v = (v - pivot).astype(np.float32)
                col = np.stack([ao, ao, ao, np.ones_like(ao)], 1).astype(np.float32)
                prims.append({
                    "attributes": {
                        "POSITION": self._accessor(v, 5126, "VEC3", 34962, minmax=True),
                        "NORMAL": self._accessor(n.astype(np.float32), 5126, "VEC3", 34962),
                        "COLOR_0": self._accessor(col, 5126, "VEC4", 34962)},
                    "indices": self._accessor(f.astype(np.uint32).reshape(-1), 5125, "SCALAR", 34963),
                    "material": self._material(mname)})
            self.gltf["meshes"].append({"name": name, "primitives": prims})
            node["mesh"] = len(self.gltf["meshes"]) - 1
        self.gltf["nodes"].append(node)
        idx = len(self.gltf["nodes"]) - 1
        self.node_index[name] = (idx, pivot)
        if parent is None:
            self.gltf["scenes"][0]["nodes"].append(idx)
        else:
            pidx, _ = self.node_index[parent]
            self.gltf["nodes"][pidx].setdefault("children", []).append(idx)
        return idx

    def pivot_of(self, name):
        return self.node_index[name][1]

    def save(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.gltf["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps(self.gltf, separators=(",", ":")).encode()
        while len(js) % 4:
            js += b" "
        total = 12 + 8 + len(js) + 8 + len(self.bin)
        with open(path, "wb") as fh:
            fh.write(struct.pack("<III", 0x46546C67, 2, total))
            fh.write(struct.pack("<II", len(js), 0x4E4F534A)); fh.write(js)
            fh.write(struct.pack("<II", len(self.bin), 0x004E4942)); fh.write(self.bin)
