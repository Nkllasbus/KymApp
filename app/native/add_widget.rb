# Fügt dem von Capacitor erzeugten Xcode-Projekt das Widget und die Brücke hinzu.
require 'xcodeproj'
root = File.expand_path(ARGV[0]) # .../ios/App
native = File.expand_path(ARGV[1]) # .../app/native
proj = Xcodeproj::Project.open(File.join(root, 'App.xcodeproj'))
app = proj.targets.find { |t| t.name == 'App' }

# Brücke + eigener View-Controller ins App-Ziel
grp = proj.main_group['App']
%w[WidgetBridgePlugin.swift KymViewController.swift].each do |f|
  FileUtils.cp(File.join(native, f), File.join(root, 'App', f))
  app.add_file_references([grp.new_reference(f)])
end
FileUtils.cp(File.join(native, 'App.entitlements'), File.join(root, 'App', 'App.entitlements'))
grp.new_reference('App.entitlements')
app.build_configurations.each { |c| c.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'App/App.entitlements' }

# Widget-Erweiterung
wdir = File.join(root, 'GymWidget')
FileUtils.mkdir_p(wdir)
%w[GymWidget.swift Info.plist GymWidget.entitlements].each { |f| FileUtils.cp(File.join(native, 'GymWidget', f), File.join(wdir, f)) }
wgrp = proj.main_group.new_group('GymWidget', 'GymWidget')
w = proj.new_target(:app_extension, 'GymWidget', :ios, '17.0')
w.add_file_references([wgrp.new_reference('GymWidget.swift')])
wgrp.new_reference('Info.plist')
wgrp.new_reference('GymWidget.entitlements')
w.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'de.nkllasbus.kym.widget'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = 'GymWidget/Info.plist'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['CODE_SIGN_ENTITLEMENTS'] = 'GymWidget/GymWidget.entitlements'
  s['SWIFT_VERSION'] = '5.0'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['SKIP_INSTALL'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
end
%w[WidgetKit SwiftUI].each do |fw|
  ref = proj.frameworks_group.new_file("System/Library/Frameworks/#{fw}.framework", :sdk_root)
  w.frameworks_build_phase.add_file_reference(ref, true)
end
app.add_dependency(w)
embed = app.new_copy_files_build_phase('Embed Foundation Extensions')
embed.dst_subfolder_spec = '13'
bf = embed.add_file_reference(w.product_reference, true)
bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
proj.save

# Storyboard: eigenen Controller verwenden
sb = File.join(root, 'App', 'Base.lproj', 'Main.storyboard')
t = File.read(sb)
t = t.sub(/customClass="CAPBridgeViewController" customModule="Capacitor"/, 'customClass="KymViewController" customModule="App" customModuleProvider="target"')
File.write(sb, t)
puts 'Widget hinzugefügt'
