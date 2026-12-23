import json
import pathlib
import shutil
import zipfile
from xml.sax.saxutils import escape, quoteattr

root = pathlib.Path(__file__).resolve().parent
shutil.copyfile(root.parent / "shared" / "topaz.tmLanguage.json", root / "syntaxes" / "topaz.tmLanguage.json")
for notice in ("LICENSE.txt", "NOTICE.txt"):
    shutil.copyfile(root.parents[1] / "release" / notice, root / notice)

manifest = json.loads((root / "package.json").read_text(encoding="utf-8"))

included = ["package.json", "language-configuration.json", "README.md", "CHANGELOG.md", "LICENSE.txt", "NOTICE.txt"]
for folder in ("images", "snippets", "src", "syntaxes", "templates"):
    included += sorted(p.relative_to(root).as_posix() for p in (root / folder).rglob("*") if p.is_file())

vsixmanifest = f"""<?xml version="1.0" encoding="utf-8"?>
<PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011">
  <Metadata>
    <Identity Language="en-US" Id={quoteattr(manifest["name"])} Version={quoteattr(manifest["version"])} Publisher={quoteattr(manifest["publisher"])}/>
    <DisplayName>{escape(manifest["displayName"])}</DisplayName>
    <Description xml:space="preserve">{escape(manifest["description"])}</Description>
    <Categories>{escape(",".join(manifest["categories"]))}</Categories>
    <Properties>
      <Property Id="Microsoft.VisualStudio.Code.Engine" Value={quoteattr(manifest["engines"]["vscode"])}/>
    </Properties>
    <Icon>extension/{escape(manifest["icon"])}</Icon>
  </Metadata>
  <Installation>
    <InstallationTarget Id="Microsoft.VisualStudio.Code"/>
  </Installation>
  <Dependencies/>
  <Assets>
    <Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Content.Details" Path="extension/README.md" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Content.Changelog" Path="extension/CHANGELOG.md" Addressable="true"/>
    <Asset Type="Microsoft.VisualStudio.Services.Icons.Default" Path="extension/{escape(manifest["icon"])}" Addressable="true"/>
  </Assets>
</PackageManifest>
"""

types = {".json": "application/json", ".js": "application/javascript", ".md": "text/markdown",
         ".png": "image/png", ".tpz": "text/plain", ".tpk": "text/plain", ".vsixmanifest": "text/xml", ".txt": "text/plain"}
content_types = ('<?xml version="1.0" encoding="utf-8"?>\n'
                 '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
                 + "".join(f'<Default Extension="{k}" ContentType="{v}"/>' for k, v in types.items())
                 + "</Types>\n")

output = root / "dist" / f'{manifest["name"]}-{manifest["version"]}.vsix'
output.parent.mkdir(exist_ok=True)

with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as archive:
    archive.writestr("extension.vsixmanifest", vsixmanifest)
    archive.writestr("[Content_Types].xml", content_types)
    for name in included:
        archive.write(root / name, "extension/" + name)

print(output)
