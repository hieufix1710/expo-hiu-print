require 'json'

package = JSON.parse(File.read(File.join(__dir__, '..', 'package.json')))

Pod::Spec.new do |s|
  s.name           = 'ExpoHiuPrint'
  s.version        = package['version']
  s.summary        = package['description'] || 'Thermal printer module for Waitee POS'
  s.description    = package['description'] || 'Thermal printer module for Waitee POS'
  s.license        = package['license'] || 'MIT'
  s.author         = package['author'] || 'hiun'
  s.homepage       = package['homepage'] || 'https://github.com/hieufix1710/expo-hiu-print'
  s.platforms      = {
    :ios => '15.1',
    :tvos => '15.1'
  }
  s.swift_version  = '5.9'
  s.source         = { :path => '.' }
  s.static_framework = true

  s.dependency 'ExpoModulesCore'

  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
  }

  s.source_files = "**/*.{h,m,mm,swift,hpp,cpp}"
end
