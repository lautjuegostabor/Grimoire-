#!/usr/bin/env python3
"""Fail closed on mismatched catalogs, identities, resources or target boundaries."""
import argparse, json, pathlib, plistlib, re, subprocess
ROOT=pathlib.Path(__file__).resolve().parents[1]
def read(path): return (ROOT/path).read_text()
def check_source():
    from sye_symbols import check_source as check_sye_source
    check_sye_source(ROOT)
    from muted_symbols import check_source as check_muted_source
    check_muted_source(ROOT)
    catalog=json.loads(read("controls.json"))
    ids=[item["id"] for item in catalog]
    assert len(ids)==32 and len(ids)==len(set(ids))
    registry=read("Shared/ControlCatalog.swift")
    assert set(re.findall(r'\.init\(id: "([^"]+)"',registry))==set(ids)
    for item in catalog:
        assert (ROOT/item["off"]["file"]).is_file()
        for state in ("on","off","charging"):
            if item.get(state):
                assert (ROOT/item[state]["file"]).is_file(),item["id"]
    control=read("Widget/ConnectivityControls.swift")
    assert set(re.findall(r'(?:NativeToggle|NativeButton|RefreshControl)\(id: "([^"]+)"\)',control))==set(ids)
    project=read("project.yml")
    for identifier in ("com.grimoire.app","com.grimoire.app.controls","com.grimoire.app.widgets"):
        assert "PRODUCT_BUNDLE_IDENTIFIER: "+identifier+"\n" in project
    # Verify all source metadata before using a Mac compiler.
    version = re.search(r"MARKETING_VERSION: '([^']+)'", project).group(1)
    build = re.search(r"CURRENT_PROJECT_VERSION: '([^']+)'", project).group(1)
    assert re.findall(r"CFBundleShortVersionString: '([^']+)'", project) == [version]*3
    assert re.findall(r"CFBundleVersion: '([^']+)'", project) == [build]*3
    workflow = read(".github/workflows/build.yml")
    release_script = read("Tools/build_release.sh")
    assert f"name: Build Grimoire {version} ({build})" in workflow
    assert f'VERSION="{version}"' in release_script
    assert f'BUILD_NUMBER="{build}"' in release_script
    assert 'info["CFBundleShortVersionString"]==version and info["CFBundleVersion"]==build' in read("Tools/verify_integration.py")
    assert "libgrimoire_signing.a" in project
    assert "GrimoireControlsExtension.appex" in read("App/GrimoireSigning.swift")
    assert "GrimoireWidgetsExtension.appex" in read("App/GrimoireSigning.swift")
    assert "REQUIRED_PROFILE_COUNT: usize = 3" in read("Signing/lib.rs")
    intent=read("App/GrimoireSigningIntent.swift")
    assert "RenewGrimoireSigningIntent: LongRunningIntent, CancellableIntent" in intent
    assert "performBackgroundTask {" in intent and "allowedExecutionTargets: IntentExecutionTargets { .main }" in intent
    assert "beginBackgroundTask" not in intent
    assert 'identifier = "grimoire.signing.result.latest"' in intent
    assert "await RenewalResultNotification.publish(success: success" in intent
    assert 'id: "renovar_firma", name: "Renovar firma"' in registry
    assert re.search(r'id: "renovar_firma"[^\n]+isToggle: true', registry)
    assert 'NativeToggle(id: "renovar_firma")' in control
    assert "GlobalStateStore.run(" not in read("App/GrimoireDiagnosticView.swift")
    assert "renovar_firma" in registry
    assert "GrimoirePermissionsPanel()" in read("App/GrimoireApp.swift")
    assert "GrimoireActionLabel(" in read("App/GrimoirePermissionsPanel.swift")
    assert ".borderedProminent" not in read("App/GrimoirePermissionsPanel.swift")
    assert "for _ in 0..2" in read("Signing/login_once.rs")
    assert "challenge>3" in read("Signing/setup.rs")
    assert "authentication_stopped" not in read("Signing/setup.rs")
    assert "Emparejamiento conservado" in read("App/GrimoireSigningSetup.swift")
    assert "requestAuthorization" not in read("Modules/HomeWidgets/App/GrimoireWidgetsPage.swift")
    assert "ShortcutBridge.receiptReport()" in read("App/GrimoireDiagnosticView.swift")
    assert "INVENTORY_SHA256" in read("Tools/approved_artwork.py")
    assert "LEGACY_CATALOG_SHA256" in read("Tools/approved_artwork.py")
    assert "response.result.profilesVerified == true" in read("App/GrimoireSigning.swift")
    assert '"profilesVerified":true' in read("Signing/lib.rs")
    assert '"profilesVerified":false' in read("Signing/lib.rs")
    assert 'if setting == "renovar_firma"' in read("Shared/ConnectivityIntent.swift")
    bridge=read("Shared/ConnectivityIntent.swift")
    assert 'SigningCycleIndicator.finish(requestID.lowercased(), delivered:' in bridge
    assert 'if signingRequest { SigningCycleIndicator.finish(token) }' in bridge
    assert 'GrimoireCompleteRenewalIntent' not in bridge
    assert 'renewalNeedsVPNConfirmation' not in bridge
    assert 'try await ConnectivityBridge.send(spec.request(true))' in control
    assert 'age >= -1 && age < maxAge' in read("Shared/SigningCycleIndicator.swift")
    assert 'SigningCycleIndicator.active(delivered)' in control
    assert 'guard success else { throw RenewalIntentError(message) }' not in intent
    widget_page=read("Modules/HomeWidgets/App/GrimoireWidgetsPage.swift")
    assert "WidgetAppearancePanel()" not in widget_page and "Form {" not in widget_page
    assert "WidgetCatalogPreview(kind: kind)" in widget_page and ".allowsHitTesting(false)" in widget_page
    family_body = widget_page.split("private enum WidgetCatalogFamily:",1)[1].split("var representative:",1)[0]
    variants = re.findall(r"case \.\w+: return \[(.*?)\]",family_body)
    members = [v.strip().removeprefix(".") for line in variants for v in line.split(",")]
    assert len(variants)==6 and len(members)==20 and len(set(members))==20
    assert set(members)==set(re.findall(r'case (\w+) = "GrimoireWidget[^"]*"',widget_page))
    assert '"header-widgets"' in widget_page and 'ScrollView(.horizontal' in widget_page
    assert "Una pantalla, a tu manera." not in widget_page and 'PlumpyIcon("widget.catalog"' not in widget_page
    widget_sources="".join(read("Modules/HomeWidgets/Widget/"+p) for p in ("GrimoireWidget.swift","Medium04Widget.swift","SmallInfoWidget.swift","CalendarYearWidget.swift"))
    names=dict(re.findall(r'AppIntentConfiguration\(kind: "([^"]+)"[\s\S]*?\.configurationDisplayName\("([^"]+)"\)',widget_sources))
    assert len(names)==20 and len(set(names.values()))==20
    year=read("Modules/HomeWidgets/Widget/CalendarYearWidget.swift")
    assert all(x in year for x in ('CalendarYearHeading.postScriptName','CTLineGetBoundsWithOptions','Layout.monthInkHeight','Layout.progressInkHeight','AnyTransition.asymmetric','NavigationPressStyle','Layout.calendarIconX','InfoTypography.font','CalendarYearCalendar','CalendarYearBack','CalendarYearWhiteStar','finish.outerColor','finish.innerColor','config.calendar','config.event','config.progress'))
    hello=read("Modules/HomeWidgets/Widget/SmallInfoWidget.swift")
    assert '@Parameter(title: "Paleta Plumpy", default: false) var plumpy: Bool' in hello
    assert hello.count(r'\.$plumpy') == 2
    assert "var plumpy = false" in hello
    assert "config.plumpy ? Color(white: 0.78) : finish.outerColor" in hello
    assert "config.plumpy ? .white : finish.innerColor" in hello
    assert 'image("HelloGrimoire-" + asset).saturation(0).brightness(-0.24)' in hello
    assert "config.plumpy ? Color.black : Color.white" in hello
    assert '@Parameter(title: "Paleta Plumpy", default: false) var plumpy: Bool' in year
    assert year.count(r'\.$plumpy') == 2
    # Fail before xcodebuild if App Intents source parameters drift from the
    # metadata contract checked against the compiled bundles after the build.
    def intent_parameters(source, marker):
        block = source.split(marker, 1)[1].split("\\n}\\n", 1)[0]
        return set(re.findall(r"^\\s*@Parameter[^\\n]*?\\bvar\\s+(\\w+)\\s*:", block, re.M))
    expected_hello = {"plumpy","layout","simplified","showHello","japanese","pastelWeather","outer","inner","home","clock","calendar","event","weather"}
    expected_calendar = {"plumpy","simplified","layout","volteMonth","language","todayColor","pastelIcons","outer","inner","calendar","event","progress"}
    assert intent_parameters(hello, "struct SmallInfoConfiguration: WidgetConfigurationIntent") == expected_hello
    assert intent_parameters(year, "struct CalendarYearConfiguration: WidgetConfigurationIntent") == expected_calendar
    metadata_gate = read("Modules/HomeWidgets/Tools/check_shortcut_metadata.py")
    assert 'expected = {"plumpy","layout","simplified","showHello","japanese","pastelWeather","outer","inner","home","clock","calendar","event","weather"}' in metadata_gate
    assert "expected_calendar = {'plumpy','simplified','layout','volteMonth','language','todayColor','pastelIcons','outer','inner','calendar','event','progress'}" in metadata_gate
    assert "var plumpy = false" in year
    assert '.graphite: "Gris oscuro Plumpy"' in year
    assert "private var ink: Color { config.plumpy ? .black : .white }" in year
    assert "config.plumpy ? Color(white: 0.78).opacity(config.outer?.fraction ?? 1)" in year
    assert "config.plumpy ? Color.white.opacity(config.inner?.fraction ?? 1)" in year
    assert ".saturation(config.plumpy ? 0 : 1).brightness(config.plumpy ? -0.35 : 0)" in year
    assert "config.plumpy ? Color.black : Color.white" in year
    assert "enum InfoHeaderLayout" in hello
    assert "InfoHeaderLayout.titleCenterX*s, y: InfoHeaderLayout.centerY*s" in hello
    assert "static let textInset = InfoHeaderLayout.leading" in year
    assert "y: InfoHeaderLayout.centerY*s" in year
    assert "matchHello ? referenceInk.midY : ink.midY" in year
    assert "static let calendarIconX = InfoHeaderLayout.calendarIconCenterX" in year
    assert "static let calendarIconY = InfoHeaderLayout.calendarIconCenterY" in year
    assert "static let verticalGap = (innerHeight - gridInkAboveCenter - gridInkBelowCenter - eventHeight) / 3" in year
    assert '0.0625 + 0.875*fill' in year
    assert 'Owner star identity mismatch' in read("Tools/stage_calendar_year_assets.py")
    assert 'Hello calendar differs from approved source' in read("Tools/stage_calendar_year_assets.py")
    kinds=dict(re.findall(r'case (\w+) = "(GrimoireWidget[^"]*)"',widget_page))
    labels=dict(re.findall(r'case \.(\w+): return "([^"]+)"',widget_page))
    assert {v:labels[k] for k,v in kinds.items()}==names
    assert "widget.catalog" in read("App/GrimoireApp.swift")
    classic=read("Modules/HomeWidgets/Widget/GrimoireWidget.swift")
    album=read("Modules/HomeWidgets/Widget/AlbumSmallView.swift")
    assert not (ROOT/"Modules/HomeWidgets/App/GrimoireAlbumViewer.swift").exists()
    assert "FamilyRoot(entry: fixedSurfaceEntry(entry))" in classic
    assert 'requested == GWAppearanceBlur ? GWAppearanceClear' not in read("Modules/HomeWidgets/Widget/GlassDescriptorHook.m")
    assert "variants.count * 4" in widget_page
    assert "ForEach([SmallDesign.glass, .clear, .animated, .album]" in widget_page
    for name in ("albumShowClock","albumShowWeather","albumClockPosition","albumClockOval"):
        kind = "AlbumClockPosition" if name == "albumClockPosition" else "Bool"
        count = 4 if name == "albumClockPosition" else 3
        assert classic.count("var "+name+": "+kind)==count
        assert classic.count("c."+name+" = "+name)==2
    assert classic.count('var albumClockOvalOpacity: AlbumOpacity')==4
    assert classic.count('@Parameter(title: "Opacidad del óvalo", default: .full)')==3
    assert classic.count(r'\.$albumClockOvalOpacity')==3
    assert classic.count('c.albumClockOvalOpacity = albumClockOvalOpacity')==2
    assert classic.count('clockOvalOpacity: entry.configuration.albumClockOvalOpacity.fraction')==3
    assert classic.count('clockOvalOpacity: c.albumClockOvalOpacity.fraction')==1
    assert 'var clockOvalOpacity: Double = 1' in album
    assert '.opacity(clockOvalOpacity)' in album.split('private func clockFace',1)[1].split('Text(.currentDate',1)[0]
    assert album.count('.opacity(clockOvalOpacity)')==1
    assert "future.albumPhoto = loaded ?? previous" in classic
    assert "albumOpenPhoto" not in classic and "albumPhotoID" not in classic
    assert "if clockPosition == .top && showClock" in album and "if showWeather && weather.current != nil" in album
    assert ".widgetURL(" not in album
    assert "RunSystemShortcutIntent(shortcut: shortcut)" in album
    assert "action(shortcut, label:" in album
    assert "AlbumPhotoRoute" not in album + classic + read("App/GrimoireApp.swift")
    assert "UIApplication.shared.open(destination" not in read("App/GrimoireApp.swift")
    assert 'GrimoireAlbumViewer' not in read("App/GrimoireApp.swift")
    assert classic.count('@Parameter(title: "Abrir Fotos") var albumAction: SystemShortcut?') == 3
    assert 'com.grimoire.app.album' not in project
    assert 'on: "cc_renew_signing_active", off: "cc_renew_signing_button"' in registry
    assert 'Image(snapshot.appearance.symbol(enabled ? (spec.on ?? spec.off) : spec.off))' in control
    assert 'appearance.usesOriginalBlack' in control
    assert 'Image(snapshot.appearance.symbol("cc_wifi_on"))' in control
    assert 'path: Widget/Symbols.xcassets' in project
    assert 'enabled ? Color(red: 167.0/255, green: 204.0/255, blue: 181.0/255) : .white' in control
    renewal = next(c for c in json.loads(read("controls.json")) if c["id"] == "renovar_firma")
    assert renewal["on"]["file"] == renewal["off"]["file"]
    assert renewal["on"]["source_colors"] == renewal["off"]["colors"]
    assert renewal["on"]["colors"] == ["#6CAF86", "#A7CCB5"]
    for base in ("App","Shared","Widget","Modules/HomeWidgets/App","Modules/HomeWidgets/Widget"):
        for path in (ROOT/base).rglob("*.swift"):
            assert not re.search(r"clearwidget|clearsign|clearcontrol",path.read_text(),re.I), path
    assert not re.search(r"clearwidget|clearsign|clearcontrol",project,re.I)
    assert "struct SelectWidgetAppearance:" not in read("Modules/HomeWidgets/Widget/WidgetAppearancePreference.swift")
    assert "LegacyManualPDF" not in read("App/GrimoireManualView.swift")
    assert "GrimoireImportAppleWeatherIntent" in read("Modules/HomeWidgets/App/AppleWeatherIntent.swift")
    assert (ROOT / "App/ui-widget_catalog-black.png").is_file()
    assert (ROOT / "App/ui-widget_catalog-white.png").is_file()
    assert "LegacyArtwork.bundle" in project
    assert "WidgetArtwork.catalogBundle" in classic
    subprocess.run(["python3",str(ROOT/"Modules/HomeWidgets/Tools/audit_widget_catalog.py")],check=True)
    print("Source catalogs and integration contracts verified.")
def check_bundle(app):
    expected={"Grimoire": "com.grimoire.app", "GrimoireControlsExtension": "com.grimoire.app.controls", "GrimoireWidgetsExtension": "com.grimoire.app.widgets"}
    assert {p.stem for p in (app/"PlugIns").glob("*.appex")}==set(expected)-{"Grimoire"}
    for name,identifier in expected.items():
        bundle=app if name=="Grimoire" else app/"PlugIns"/(name+".appex")
        info=plistlib.loads((bundle/"Info.plist").read_bytes())
        assert info["CFBundleIdentifier"]==identifier
        assert info["CFBundleName"]=="Grimoire"
        project = read("project.yml")
        version = re.search(r"MARKETING_VERSION: '([^']+)'", project).group(1)
        build = re.search(r"CURRENT_PROJECT_VERSION: '([^']+)'", project).group(1)
        assert info["CFBundleShortVersionString"]==version and info["CFBundleVersion"]==build
        assert info["CFBundleExecutable"]==name
        assert (bundle/name).is_file()
        if name!="Grimoire":
            assert info["NSExtension"]["NSExtensionPointIdentifier"]=="com.apple.widgetkit-extension"
            assert info["CFBundleDisplayName"]=="Grimoire"
        else:
            assert info["CFBundleDisplayName"]=="\u2800"
            assert not any(x.get("CFBundleURLName") == "com.grimoire.app.album" for x in info.get("CFBundleURLTypes",[]))
    print("Three unsigned bundle identities and executable inventory verified.")
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--bundle",type=pathlib.Path);args=p.parse_args()
    check_source()
    if args.bundle:check_bundle(args.bundle)
