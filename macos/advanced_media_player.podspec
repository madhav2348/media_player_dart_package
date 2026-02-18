#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint advanced_media_player.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'advanced_media_player'
  s.version          = '0.0.1'
  s.summary          = 'Advanced media player for Flutter'
  s.description      = <<-DESC
A comprehensive cross-platform media player for Flutter with advanced features.
                       DESC
  s.homepage         = 'http://example.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Your Company' => 'email@example.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'

  s.platform = :osx, '10.11'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
