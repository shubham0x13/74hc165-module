# Requires a POSIX-compatible shell on Windows (e.g. Git Bash / sh.exe).
# Linux/macOS users can use their default shell.

# --- Project Configuration ---
project := "74hc165-module"
kicad_version := "10.0"

# --- Derived Variables ---
board := project + ".kicad_pcb"
sch_file := project + ".kicad_sch"

# --- Render Options (shared base, plus extra options for the angled and flat views) ---
render_opts := "--background transparent --quality basic --width 1024 --height 1024"
render_angled := "--rotate -45,0,45 --zoom 0.75"
render_flat := "--zoom 0.9"

# --- OS-Specific Commands ---
python := if os() == "windows" { "'C:/Program Files/KiCad/" + kicad_version + "/bin/python.exe'" } else { "python3" }
kikit_cmd := python + " -m kikit.ui"
ibom_cmd := if os() == "windows" { python + " '" + env_var("USERPROFILE") + "/Documents/KiCad/" + kicad_version + "/3rdparty/plugins/org_openscopeproject_InteractiveHtmlBom/generate_interactive_bom.py'" } else { "generate_interactive_bom" }

# Show available commands by default
default:
    @just --list

# Generate all files (fab files, schematic PDF, renders, BOMs, STEP)
all: fab schematic step render bom

# Run electrical and design rule checks (fails on any violation)
check: erc drc

# Run schematic Electrical Rules Check
erc:
    @echo "Running ERC..."
    mkdir -p fab/reports
    kicad-cli sch erc -o fab/reports/{{ project }}-erc.rpt --exit-code-violations {{ sch_file }}

# Run PCB Design Rules Check (including schematic parity)
drc:
    @echo "Running DRC..."
    mkdir -p fab/reports
    kicad-cli pcb drc -o fab/reports/{{ project }}-drc.rpt --schematic-parity --exit-code-violations {{ board }}

# Export all fabrication files (single board and panel) and their Gerber zips, after ERC/DRC pass
fab: check fab-board fab-panel

# Export single board fabrication files (Gerbers, drill) and the Gerber zip
fab-board:
    @echo "Exporting single board Gerbers and drill files..."
    mkdir -p fab/board
    kicad-cli pcb export gerbers -o fab/board/ --board-plot-params {{ board }}
    kicad-cli pcb export drill -o fab/board/ --excellon-separate-th {{ board }}
    @echo "Zipping single board Gerbers and drill files..."
    cd fab/board && {{ python }} -c "import glob, zipfile; z = zipfile.ZipFile('../{{ project }}-gerbers.zip', 'w', zipfile.ZIP_DEFLATED); [z.write(f) for f in sorted(glob.glob('*'))]; z.close()"

# Generate the panelized .kicad_pcb file (needed by fab-panel and render)
panel-pcb:
    @echo "Generating panelized board..."
    mkdir -p panel
    {{ kikit_cmd }} panelize -p panel/kikit-config.json {{ board }} panel/{{ project }}-panel.kicad_pcb

# Export panel fabrication files (Gerbers, drill) and the panel Gerber zip
fab-panel: panel-pcb
    @echo "Exporting panel Gerbers and drill files..."
    mkdir -p fab/panel
    kicad-cli pcb export gerbers -o fab/panel/ --no-protel-ext --layers F.Cu,B.Cu,F.Paste,B.Paste,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,Edge.Cuts,User.Comments panel/{{ project }}-panel.kicad_pcb
    kicad-cli pcb export drill -o fab/panel/ --excellon-separate-th panel/{{ project }}-panel.kicad_pcb
    @echo "Zipping panel Gerbers and drill files..."
    cd fab/panel && {{ python }} -c "import glob, zipfile; z = zipfile.ZipFile('../{{ project }}-panel-gerbers.zip', 'w', zipfile.ZIP_DEFLATED); [z.write(f) for f in sorted(glob.glob('*'))]; z.close()"

# Generate all Bill of Materials (CSV + Interactive HTML)
bom: bom-csv ibom

# Export standard CSV BOM for PCBA manufacturing
bom-csv:
    @echo "Exporting standard CSV BOM..."
    mkdir -p bom
    kicad-cli sch export bom -o bom/{{ project }}-bom.csv --preset "Simple BOM" {{ sch_file }}

# Export Interactive HTML BOM for manual assembly
ibom:
    @echo "Exporting Interactive HTML BOM..."
    mkdir -p bom
    {{ ibom_cmd }} --no-browser --use-ini {{ board }}

# Export schematic PDF
schematic:
    @echo "Exporting schematic PDF..."
    mkdir -p docs
    kicad-cli sch export pdf -o docs/{{ project }}-schematic.pdf --theme "KiCad Default" --no-background-color {{ sch_file }}

# Export 3D STEP model
step:
    @echo "Exporting STEP model..."
    mkdir -p cad
    kicad-cli pcb export step -o cad/{{ project }}.step --grid-origin --subst-models -f {{ board }}

# NOTE: kicad-cli render inherits your global KiCad 3D viewer settings (colors, visibility, etc.).
# The repository images were generated using KiCad's default 3D viewer configuration.
# (Depends on panel-pcb to ensure the panel board exists before rendering)

# Render 3D images
render: panel-pcb
    @echo "Rendering 3D images..."
    mkdir -p assets/images

    @echo "Rendering single board..."
    kicad-cli pcb render -o assets/images/board-front.png --side top {{ render_opts }} {{ render_angled }} {{ board }}
    kicad-cli pcb render -o assets/images/board-back.png --side bottom {{ render_opts }} {{ render_angled }} {{ board }}
    kicad-cli pcb render -o assets/images/board-top.png --side top {{ render_opts }} {{ render_flat }} {{ board }}
    kicad-cli pcb render -o assets/images/board-bottom.png --side bottom {{ render_opts }} {{ render_flat }} {{ board }}

    @echo "Rendering panelized board..."
    kicad-cli pcb render -o assets/images/panel-front.png --side top {{ render_opts }} {{ render_angled }} panel/{{ project }}-panel.kicad_pcb
    kicad-cli pcb render -o assets/images/panel-back.png --side bottom {{ render_opts }} {{ render_angled }} panel/{{ project }}-panel.kicad_pcb

# Clean all generated files (preserves tracked assets)
clean:
    @echo "Cleaning build artifacts..."
    rm -rf fab/ cad/ bom/
    rm -f docs/{{ project }}-schematic.pdf
    rm -rf panel/{{ project }}-panel.* panel/~{{ project }}-panel.* panel/.history/
