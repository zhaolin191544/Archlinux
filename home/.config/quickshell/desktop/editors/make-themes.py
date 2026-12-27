#!/usr/bin/env python3
"""One set of colours for VS Code and Zed, close to Xcode's own themes.

Usage: make-themes.py OUTPUT_DIR    writes apple.vsix and zed-apple.json
"""
import json, pathlib, sys, zipfile

OUT = pathlib.Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)

DARK = dict(kind="dark", bg="#1c1c1e", side="#232325", raised="#2c2c2e", hover="#3a3a3c", line="#38383a", fg="#f5f5f7", dim="#98989d",
            faint="#636366", accent="#0a84ff", select="#3f638b", current="#26262a", red="#ff453a", green="#32d74b", yellow="#ffd60a", orange="#ff9f0a",
            blue="#64b5ff", magenta="#ff7ab2", cyan="#6bdfff", black="#48484a", white="#e5e5ea",
            keyword="#ff7ab2", string="#ff8170", number="#d9c97c", comment="#8a99a6", type="#d0a8ff", func="#67d4c0", var="#f5f5f7",
            prop="#6bdfff", preproc="#ffa14f", constant="#d9c97c")
LIGHT = dict(kind="light", bg="#ffffff", side="#f5f5f7", raised="#ffffff", hover="#e5e5ea", line="#dcdce1", fg="#1d1d1f", dim="#6e6e73",
             faint="#aeaeb2", accent="#007aff", select="#b4d8fd", current="#f2f6fc", red="#d70015", green="#1e8537", yellow="#9a6700", orange="#c04c00",
             blue="#0063d1", magenta="#ad3da4", cyan="#0a7285", black="#1d1d1f", white="#8e8e93",
             keyword="#ad3da4", string="#c41a16", number="#272ad8", comment="#5d6c79", type="#703daa", func="#2f6f76", var="#1d1d1f",
             prop="#0f68a0", preproc="#78492a", constant="#272ad8")


def vscode(c):
    clear = "#00000000"
    colours = {
        "focusBorder": clear, "foreground": c["fg"], "descriptionForeground": c["dim"], "icon.foreground": c["dim"], "errorForeground": c["red"],
        "widget.border": c["line"], "widget.shadow": "#00000040", "selection.background": c["select"], "sash.hoverBorder": c["accent"],
        "textLink.foreground": c["accent"], "textLink.activeForeground": c["accent"],
        "editor.background": c["bg"], "editor.foreground": c["fg"], "editorLineNumber.foreground": c["faint"], "editorLineNumber.activeForeground": c["fg"],
        "editorCursor.foreground": c["accent"], "editor.selectionBackground": c["select"], "editor.inactiveSelectionBackground": c["select"] + "80",
        "editor.lineHighlightBackground": c["current"], "editor.lineHighlightBorder": clear, "editor.findMatchBackground": c["yellow"] + "80",
        "editor.findMatchHighlightBackground": c["yellow"] + "38", "editorIndentGuide.background1": c["line"], "editorIndentGuide.activeBackground1": c["faint"],
        "editorWidget.background": c["raised"], "editorHoverWidget.background": c["raised"], "editorSuggestWidget.selectedBackground": c["accent"],
        "editorSuggestWidget.selectedForeground": "#ffffff", "editorSuggestWidget.selectedIconForeground": "#ffffff",
        "editorSuggestWidget.focusHighlightForeground": "#ffffff", "editorSuggestWidget.highlightForeground": c["accent"],
        "editorGutter.addedBackground": c["green"], "editorGutter.modifiedBackground": c["accent"], "editorGutter.deletedBackground": c["red"],
        "editorOverviewRuler.border": clear, "scrollbar.shadow": clear, "scrollbarSlider.background": c["dim"] + "40",
        "scrollbarSlider.hoverBackground": c["dim"] + "70", "scrollbarSlider.activeBackground": c["dim"] + "90",
        "titleBar.activeBackground": c["side"], "titleBar.inactiveBackground": c["side"], "titleBar.activeForeground": c["fg"],
        "titleBar.inactiveForeground": c["dim"], "titleBar.border": clear, "commandCenter.background": c["hover"] + "80", "commandCenter.border": clear,
        "commandCenter.foreground": c["dim"],
        "sideBar.background": c["side"], "sideBar.foreground": c["fg"], "sideBar.border": clear, "sideBarTitle.foreground": c["dim"],
        "sideBarSectionHeader.background": clear, "sideBarSectionHeader.border": clear, "sideBarSectionHeader.foreground": c["dim"],
        "activityBar.background": c["side"], "activityBar.border": clear, "activityBar.foreground": c["accent"], "activityBar.inactiveForeground": c["dim"],
        "activityBar.activeBorder": clear, "activityBarTop.foreground": c["accent"], "activityBarTop.inactiveForeground": c["dim"], "activityBarTop.activeBorder": clear,
        "activityBarBadge.background": c["accent"], "activityBarBadge.foreground": "#ffffff", "badge.background": c["accent"], "badge.foreground": "#ffffff",
        "list.activeSelectionBackground": c["accent"], "list.activeSelectionForeground": "#ffffff", "list.activeSelectionIconForeground": "#ffffff",
        "list.inactiveSelectionBackground": c["hover"], "list.hoverBackground": c["hover"] + "80", "list.focusOutline": clear,
        "list.highlightForeground": c["accent"], "list.focusHighlightForeground": "#ffffff", "tree.indentGuidesStroke": c["line"],
        "editorGroupHeader.tabsBackground": c["side"], "editorGroupHeader.tabsBorder": clear, "editorGroup.border": c["line"],
        "tab.activeBackground": c["bg"], "tab.activeForeground": c["fg"], "tab.activeBorder": clear, "tab.activeBorderTop": clear, "tab.border": clear,
        "tab.inactiveBackground": c["side"], "tab.inactiveForeground": c["dim"], "tab.hoverBackground": c["hover"] + "80", "tab.selectedBorderTop": clear,
        "breadcrumb.background": c["bg"], "breadcrumb.foreground": c["dim"],
        # The panel: Problems, Output, Debug Console, Terminal, Ports.
        "panel.background": c["bg"], "panel.border": c["line"], "panelTitle.activeForeground": c["fg"], "panelTitle.inactiveForeground": c["dim"],
        "panelTitle.activeBorder": c["accent"], "panelTitleBadge.background": c["accent"], "panelTitleBadge.foreground": "#ffffff",
        "gitDecoration.modifiedResourceForeground": c["orange"], "gitDecoration.untrackedResourceForeground": c["green"], "gitDecoration.addedResourceForeground": c["green"],
        "gitDecoration.deletedResourceForeground": c["red"], "gitDecoration.ignoredResourceForeground": c["faint"], "gitDecoration.conflictingResourceForeground": c["orange"],
        "statusBar.background": c["side"], "statusBar.foreground": c["dim"], "statusBar.border": clear, "statusBar.noFolderBackground": c["side"],
        "statusBar.debuggingBackground": c["orange"], "statusBar.debuggingForeground": "#ffffff", "statusBarItem.remoteBackground": c["side"],
        "statusBarItem.remoteForeground": c["dim"], "statusBarItem.hoverBackground": c["hover"],
        "input.background": c["hover"] + ("80" if c["kind"] == "dark" else "66"), "input.border": clear, "input.foreground": c["fg"], "input.placeholderForeground": c["dim"],
        "inputOption.activeBackground": c["accent"] + "55", "dropdown.background": c["raised"], "dropdown.border": c["line"],
        "button.background": c["accent"], "button.foreground": "#ffffff", "button.border": clear, "button.secondaryBackground": c["hover"], "button.secondaryForeground": c["fg"],
        "quickInput.background": c["raised"], "quickInputList.focusBackground": c["accent"], "quickInputList.focusForeground": "#ffffff",
        "menu.background": c["raised"], "menu.foreground": c["fg"], "menu.selectionBackground": c["accent"], "menu.selectionForeground": "#ffffff", "menu.border": c["line"],
        "menu.separatorBackground": c["line"], "notifications.background": c["raised"], "notificationCenterHeader.background": c["raised"],
        "terminal.background": c["bg"], "terminal.foreground": c["fg"], "terminalCursor.foreground": c["accent"], "terminal.selectionBackground": c["select"],
        "terminal.tab.activeBorder": c["accent"], "terminalCommandDecoration.defaultBackground": c["faint"],
        "terminalCommandDecoration.successBackground": c["green"], "terminalCommandDecoration.errorBackground": c["red"],
    }
    for name in ("Red", "Green", "Yellow", "Blue", "Magenta", "Cyan", "White"):
        colours[f"terminal.ansi{name}"] = colours[f"terminal.ansiBright{name}"] = c[name.lower()]
    colours["terminal.ansiBlack"], colours["terminal.ansiBrightBlack"] = c["black"], c["dim"]
    rules = [("keyword", ["keyword", "storage", "storage.type.function", "variable.language", "constant.language"], "bold"),
             ("string", ["string", "constant.character", "punctuation.definition.string"], ""), ("number", ["constant.numeric"], ""),
             ("comment", ["comment", "punctuation.definition.comment"], "italic"),
             ("type", ["entity.name.type", "entity.name.class", "support.type", "support.class", "storage.type.built-in", "entity.other.inherited-class"], ""),
             ("func", ["entity.name.function", "support.function", "meta.function-call.generic"], ""), ("prop", ["variable.other.property", "support.type.property-name", "entity.other.attribute-name", "variable.other.member"], ""),
             ("keyword", ["entity.name.tag"], ""), ("preproc", ["keyword.control.directive", "punctuation.definition.directive", "entity.name.function.preprocessor", "meta.preprocessor", "entity.name.function.decorator"], ""),
             ("fg", ["keyword.operator", "variable", "punctuation"], ""), ("func", ["markup.heading"], "bold"), ("prop", ["markup.underline.link"], "underline"),
             ("green", ["markup.inserted"], ""), ("red", ["markup.deleted", "invalid"], ""), ("fg", ["markup.bold"], "bold"), ("fg", ["markup.italic"], "italic")]
    return {"type": c["kind"], "colors": colours, "semanticHighlighting": True,
            "tokenColors": [{"scope": s, "settings": {"foreground": c[k], "fontStyle": style}} for k, s, style in rules],
            "semanticTokenColors": {"macro": c["preproc"], "property": c["prop"], "type": c["type"], "class": c["type"], "struct": c["type"], "enum": c["type"],
                                    "function": c["func"], "method": c["func"], "enumMember": c["constant"], "namespace": c["type"], "parameter": c["fg"], "variable": c["fg"]}}


def zed(c):
    dark = c["kind"] == "dark"
    side, page = c["side"], c["bg"]
    clear, raised = "#00000000", c["raised"]
    s = {"background.appearance": "opaque", "background": side, "border": c["line"], "border.variant": c["line"], "border.focused": c["accent"], "border.selected": c["accent"],
         "border.transparent": clear, "border.disabled": c["line"], "elevated_surface.background": raised, "surface.background": raised if not dark else c["side"],
         "element.background": c["hover"] + "99", "element.hover": c["hover"], "element.active": c["hover"], "element.selected": c["accent"] + "59",
         "ghost_element.background": clear, "ghost_element.hover": c["hover"] + "99", "ghost_element.active": c["hover"], "ghost_element.selected": c["accent"] + "59",
         "text": c["fg"], "text.muted": c["dim"], "text.placeholder": c["faint"], "text.disabled": c["faint"], "text.accent": c["accent"],
         "icon": c["fg"], "icon.muted": c["dim"], "icon.disabled": c["faint"], "icon.placeholder": c["dim"], "icon.accent": c["accent"],
         "status_bar.background": side, "title_bar.background": side, "title_bar.inactive_background": side, "toolbar.background": page,
         "tab_bar.background": side, "tab.inactive_background": side, "tab.active_background": page, "panel.background": side, "panel.focused_border": clear,
         "pane.focused_border": clear, "search.match_background": c["yellow"] + "59", "drop_target.background": c["accent"] + "40",
         "scrollbar.thumb.background": c["dim"] + "55", "scrollbar.thumb.hover_background": c["dim"] + "80", "scrollbar.track.background": clear, "scrollbar.track.border": clear, "scrollbar.thumb.border": clear,
         "editor.background": page, "editor.gutter.background": page, "editor.foreground": c["fg"], "editor.active_line.background": (c["hover"] + "59"), "editor.line_number": c["faint"] if not dark else c["dim"] + "b3",
         "editor.active_line_number": c["fg"], "editor.invisible": c["faint"], "editor.wrap_guide": c["line"], "editor.document_highlight.read_background": c["accent"] + "33", "editor.document_highlight.write_background": c["accent"] + "33",
         "terminal.background": page, "terminal.foreground": c["fg"], "terminal.bright_foreground": c["fg"], "terminal.dim_foreground": c["dim"], "link_text.hover": c["accent"],
         "version_control.added": c["green"], "version_control.modified": c["accent"], "version_control.deleted": c["red"]}
    for name in ("red", "green", "yellow", "blue", "magenta", "cyan", "white"):
        s[f"terminal.ansi.{name}"] = s[f"terminal.ansi.bright_{name}"] = c[name]
    s["terminal.ansi.black"], s["terminal.ansi.bright_black"] = c["black"], c["dim"]
    for name, colour in dict(error="red", warning="orange", success="green", created="green", modified="orange", deleted="red", conflict="orange", info="accent", hint="dim", ignored="faint", hidden="dim", predictive="faint", renamed="accent", unreachable="faint").items():
        s[name] = c[colour]
        s[name + ".background"], s[name + ".border"] = c[colour] + "26", c[colour] + "4d"
    s["players"] = [{"cursor": c["accent"], "background": c["accent"], "selection": c["select"] + "b3"}]
    syntax = {"keyword": ("keyword", 700), "string": ("string", None), "string.escape": ("number", None), "string.special": ("string", None), "number": ("number", None), "boolean": ("keyword", 700), "comment": ("comment", None), "comment.doc": ("comment", None),
              "type": ("type", None), "constructor": ("type", None), "enum": ("type", None), "variant": ("constant", None), "function": ("func", None), "property": ("prop", None), "attribute": ("preproc", None), "constant": ("constant", None), "preproc": ("preproc", None),
              "variable": ("fg", None), "variable.special": ("keyword", 700), "operator": ("fg", None), "punctuation": ("fg", None), "punctuation.bracket": ("fg", None), "punctuation.delimiter": ("dim", None), "tag": ("keyword", None), "label": ("prop", None),
              "title": ("func", 700), "emphasis": ("fg", None), "emphasis.strong": ("fg", 700), "link_text": ("prop", None), "link_uri": ("prop", None), "hint": ("dim", None), "predictive": ("faint", None), "text.literal": ("string", None), "primary": ("fg", None), "embedded": ("fg", None)}
    s["syntax"] = {k: {"color": c[v], "font_style": "italic" if k.startswith("comment") else None, "font_weight": w} for k, (v, w) in syntax.items()}
    return {"name": f"Apple {'Dark' if dark else 'Light'}", "appearance": c["kind"], "style": s}


(OUT / "zed-apple.json").write_text(json.dumps({"$schema": "https://zed.dev/schema/themes/v0.2.0.json", "name": "Apple", "author": "desktop", "themes": [zed(DARK), zed(LIGHT)]}, indent=1))
package = {"name": "apple-theme", "displayName": "Apple", "publisher": "desktop", "version": "1.0.0", "engines": {"vscode": "^1.80.0"}, "categories": ["Themes"],
           "contributes": {"themes": [{"label": "Apple Dark", "uiTheme": "vs-dark", "path": "./dark.json"}, {"label": "Apple Light", "uiTheme": "vs", "path": "./light.json"}]}}
with zipfile.ZipFile(OUT / "apple.vsix", "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", '<?xml version="1.0" encoding="utf-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="json" ContentType="application/json"/><Default Extension="vsixmanifest" ContentType="text/xml"/></Types>')
    z.writestr("extension.vsixmanifest", '<?xml version="1.0" encoding="utf-8"?><PackageManifest Version="2.0.0" xmlns="http://schemas.microsoft.com/developer/vsx-schema/2011"><Metadata><Identity Language="en-US" Id="apple-theme" Version="1.0.0" Publisher="desktop"/><DisplayName>Apple</DisplayName><Description>Colours close to Xcode</Description><Categories>Themes</Categories></Metadata><Installation><InstallationTarget Id="Microsoft.VisualStudio.Code"/></Installation><Dependencies/><Assets><Asset Type="Microsoft.VisualStudio.Code.Manifest" Path="extension/package.json" Addressable="true"/></Assets></PackageManifest>')
    z.writestr("extension/package.json", json.dumps(package))
    z.writestr("extension/dark.json", json.dumps(vscode(DARK)))
    z.writestr("extension/light.json", json.dumps(vscode(LIGHT)))
