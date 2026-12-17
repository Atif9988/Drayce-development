"""Verify the package whitelist, contents, and generated Roblox model."""
from pathlib import Path
import json
import sys
import zipfile
import xml.etree.ElementTree as ET
import tomllib

MODULES = {"TableUtils", "Signal", "RateLimiter", "Retry", "DataValidator", "ResourceManager", "Persistence"}
EXPECTED = {"wally.toml", "default.project.json", "LICENSE", "src/Utilities/init.luau"}
EXPECTED |= {f"src/Utilities/{module}.luau" for module in MODULES}

if "--verify-model" in sys.argv:
    root = ET.parse("build/wally-package.rbxmx").getroot()
    items = root.findall("./Item")
    assert len(items) == 1 and items[0].attrib.get("class") == "ModuleScript"
    children = items[0].findall("./Item")
    assert len(children) == len(MODULES)
    assert all(child.attrib.get("class") == "ModuleScript" for child in children)
    assert {child.findtext("./Properties/string[@name='Name']") for child in children} == MODULES
    print("Wally archive Rojo model structure verified")
else:
    with zipfile.ZipFile("build/drayce-development.zip") as archive:
        files = [entry.filename for entry in archive.infolist() if not entry.is_dir()]
        assert len(files) == len(EXPECTED) and set(files) == EXPECTED, files
        assert {entry.filename.rstrip("/") for entry in archive.infolist() if entry.is_dir()} <= {"src", "src/Utilities"}
        manifest = tomllib.loads(archive.read("wally.toml").decode())
        assert manifest["package"]["private"] is True
        assert manifest["package"]["version"] == "0.5.0"
        assert manifest["package"]["name"] == "atif9988/drayce-development"
        assert not manifest.get("dependencies")
        project = json.loads(archive.read("default.project.json"))
        assert project["tree"] == {"$path": "src/Utilities"}
        for path in EXPECTED - {"default.project.json"}:
            assert archive.read(path) == Path(path).read_bytes(), path
        # Extract only after exact file and directory allowlist validation.
        destination = Path("build/wally-verified")
        for path in EXPECTED:
            target = destination / path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(archive.read(path))
    print("Wally archive verified: only manifest, project, license and eight module files")
