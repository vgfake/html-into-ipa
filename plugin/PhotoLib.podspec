Pod::Spec.new do |s|
  s.name = 'PhotoLib'
  s.version = '1.0.0'
  s.summary = 'Access to the iOS photo library'
  s.license = 'MIT'
  s.homepage = 'https://github.com/vgfake/html-into-ipa'
  s.author = 'vgfake'
  s.source = { :git => 'https://github.com/vgfake/html-into-ipa.git', :tag => s.version.to_s }
  s.source_files = 'ios/**/*.swift'
  s.ios.deployment_target = '14.0'
  s.dependency 'Capacitor'
  s.swift_version = '5.1'
end
