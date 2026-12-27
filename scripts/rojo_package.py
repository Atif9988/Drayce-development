"""Check the generated Roblox XML instance hierarchy, not runtime behavior."""
from pathlib import Path
import xml.etree.ElementTree as ET

EXPECTED = {"TableUtils", "Signal", "RateLimiter", "Retry", "DataValidator", "ResourceManager", "Persistence"}

def name(item):
    return item.findtext("./Properties/string[@name='Name']")

def source(item):
    matches = [p for p in item.findall("./Properties/*") if p.attrib.get("name") == "Source"]
    assert len(matches) == 1 and matches[0].tag in {"string", "ProtectedString"}
    return matches[0].text

def verify_package(item, expected_name="DrayceDevelopment"):
    assert item.attrib.get("class") == "ModuleScript"
    assert name(item) == expected_name
    children = item.findall("./Item")
    assert {name(child) for child in children} == EXPECTED, "Unexpected package modules"
    assert all(child.attrib.get("class") == "ModuleScript" for child in children)
    assert len(children) == len(EXPECTED)
    assert source(item) == Path('src/Utilities/init.luau').read_text(encoding="utf-8")
    for child in children:
        assert not child.findall("./Item"), name(child)
        assert source(child) == Path(f'src/Utilities/{name(child)}.luau').read_text(encoding="utf-8"), name(child)


def verify_place(filename, script_name, script_path, *, modules=None):
    """Check the package and the exact set of scripts in a generated test place."""
    root = ET.parse(Path("build") / filename).getroot()
    servers = [x for x in root.iter("Item") if x.get("class") == "ServerScriptService"]
    assert len(servers) == 1
    children = servers[0].findall("./Item")
    items = {name(x): x for x in children}
    modules = modules or {}
    expected = {"DrayceDevelopment", script_name, *modules}
    assert len(children) == len(expected) and set(items) == expected, filename
    package = items["DrayceDevelopment"]
    verify_package(package)
    scripts = {x for x in root.iter("Item") if x.get("class") in {"Script", "LocalScript", "ModuleScript"}}
    assert scripts == set(children) | set(package.findall("./Item")), "Unexpected script in " + filename
    for key, path in {script_name: script_path, **modules}.items():
        assert items[key].get("class") == ("Script" if key == script_name else "ModuleScript")
        assert source(items[key]) == Path(path).read_text(encoding="utf-8"), path
    return source(items[script_name])
