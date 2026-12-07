# Aggiunge al progetto Xcode l'estensione "TurniWidgets" (widget iPhone).
# Viene lanciato da Codemagic (codemagic.yaml) prima di "flutter build ios".
# Si può rilanciare: se l'estensione c'è già, non fa nulla.

require 'xcodeproj'
require 'fileutils'

PROGETTO = 'ios/Runner.xcodeproj'
NOME = 'TurniWidgets'
FILE_SWIFT = %w[TurniWidgetsBundle.swift Modello.swift TurniDati.swift Calendario.swift Mensa.swift]

# I file Swift del widget stanno in widget_nativi/ios/TurniWidgets.
FileUtils.mkdir_p("ios/#{NOME}")
FileUtils.cp(Dir["widget_nativi/ios/#{NOME}/*"], "ios/#{NOME}")

project = Xcodeproj::Project.open(PROGETTO)
app = project.targets.find { |t| t.name == 'Runner' }
abort('Target Runner non trovato') unless app

# Schema URL "turni2027://" per aprire l'app dal widget.
plist_app = 'ios/Runner/Info.plist'
info = Xcodeproj::Plist.read_from_path(plist_app)
tipi = info['CFBundleURLTypes'] || []
unless tipi.any? { |t| (t['CFBundleURLSchemes'] || []).include?('turni2027') }
  tipi << { 'CFBundleURLName' => 'turni2027', 'CFBundleURLSchemes' => ['turni2027'] }
  info['CFBundleURLTypes'] = tipi
  Xcodeproj::Plist.write_to_path(info, plist_app)
  puts 'Aggiunto lo schema turni2027:// a Info.plist'
end

if project.targets.any? { |t| t.name == NOME }
  puts "#{NOME} è già nel progetto"
  exit 0
end

# Identificativo dell'app e versione (da pubspec.yaml).
id_app = app.build_configurations.map { |c| c.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] }.compact.first
abort('PRODUCT_BUNDLE_IDENTIFIER non trovato') unless id_app
versione = File.read('pubspec.yaml')[/^version:\s*([^\s]+)/, 1] || '1.0.0+1'
nome_ver, numero_ver = versione.split('+')
numero_ver ||= '1'

ext = project.new_target(:app_extension, NOME, :ios, '17.0')

gruppo = project.main_group.find_subpath(NOME, true)
gruppo.set_source_tree('<group>')
gruppo.set_path(NOME)
FILE_SWIFT.each do |f|
  ref = gruppo.new_reference(f)
  ext.source_build_phase.add_file_reference(ref)
end
gruppo.new_reference('Info.plist')

ext.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['PRODUCT_BUNDLE_IDENTIFIER'] = "#{id_app}.#{NOME}"
  s['INFOPLIST_FILE'] = "#{NOME}/Info.plist"
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['SWIFT_VERSION'] = '5.0'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '17.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['MARKETING_VERSION'] = nome_ver
  s['CURRENT_PROJECT_VERSION'] = numero_ver
  s['SKIP_INSTALL'] = 'YES'
  s['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks'
  s['CODE_SIGNING_ALLOWED'] = 'NO'
  s['CODE_SIGNING_REQUIRED'] = 'NO'
  s['CODE_SIGN_IDENTITY'] = ''
  s['DEVELOPMENT_TEAM'] = ''
  s['SWIFT_EMIT_LOC_STRINGS'] = 'YES'
end

# Inserisce il widget dentro l'app (PlugIns), prima di "Thin Binary"
# per evitare l'errore "Cycle inside Runner".
fase = app.new_copy_files_build_phase('Embed Foundation Extensions')
fase.symbol_dst_subfolder_spec = :plug_ins
bf = fase.add_file_reference(ext.product_reference)
bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
app.build_phases.delete(fase)
i = app.build_phases.index { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
app.build_phases.insert(i || app.build_phases.size, fase)

app.add_dependency(ext)
project.save
puts "Aggiunta l'estensione #{NOME} (#{id_app}.#{NOME})"
