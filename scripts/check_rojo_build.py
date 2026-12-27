"""Check the generated model and demo against the repository sources."""
import xml.etree.ElementTree as ET
from rojo_package import verify_package, verify_place

roots = ET.parse("build/DrayceDevelopment.rbxmx").findall("./Item")
assert len(roots) == 1
verify_package(roots[0])
verify_place("DrayceDevelopmentDemo.rbxlx", "Demo", "examples/roblox/demo.server.luau")
print("Rojo model and demo instance structure and embedded source verified")
