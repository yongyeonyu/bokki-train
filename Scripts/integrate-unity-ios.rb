#!/usr/bin/env ruby
# frozen_string_literal: true

require 'pathname'
require 'xcodeproj'

ROOT = Pathname.new(File.expand_path('..', __dir__))
PROJECT_PATH = ROOT.join('TaptionTrain.xcodeproj')
UNITY_PROJECT_PATH = ROOT.join(
  'Unity', 'TaptionTrainRailWorld', 'Builds', 'iOS', 'Unity-iPhone.xcodeproj'
)
UNITY_PROJECT_RELATIVE = 'Unity/TaptionTrainRailWorld/Builds/iOS/Unity-iPhone.xcodeproj'
UNITY_DATA_RELATIVE = 'Unity/TaptionTrainRailWorld/Builds/iOS/Data'

abort("Missing Unity export: #{UNITY_PROJECT_PATH}") unless UNITY_PROJECT_PATH.exist?
abort("Missing matched Unity Data: #{ROOT.join(UNITY_DATA_RELATIVE)}") unless ROOT.join(UNITY_DATA_RELATIVE).directory?

project = Xcodeproj::Project.open(PROJECT_PATH)
app_target = project.targets.find { |target| target.name == 'TaptionTrain' }
abort('TaptionTrain target not found') unless app_target

app_group = project.main_group.groups.find { |group| group.display_name == 'TaptionTrain' }
frameworks_group = project.main_group.groups.find { |group| group.display_name == 'Frameworks' }
abort('TaptionTrain or Frameworks group not found') unless app_group && frameworks_group

unity_project_reference = project.reference_for_path(UNITY_PROJECT_PATH.to_s)
unity_project_reference ||= frameworks_group.new_reference(UNITY_PROJECT_RELATIVE, :group)

unity_project = Xcodeproj::Project.open(UNITY_PROJECT_PATH)
unity_target = unity_project.targets.find { |target| target.name == 'UnityFramework' }
abort('UnityFramework target not found in generated export') unless unity_target
app_target.add_dependency(unity_target)

unity_framework_proxy = project.objects.grep(Xcodeproj::Project::Object::PBXReferenceProxy).find do |proxy|
  proxy.path == 'UnityFramework.framework'
end
abort('UnityFramework product proxy was not created') unless unity_framework_proxy

app_target.frameworks_build_phase.add_file_reference(unity_framework_proxy, true)
embed_phase = app_target.copy_files_build_phases.find { |phase| phase.name == 'Embed Unity Framework' }
embed_phase ||= app_target.new_copy_files_build_phase('Embed Unity Framework')
embed_phase.dst_subfolder_spec = '10'
embed_file = embed_phase.add_file_reference(unity_framework_proxy, true)
embed_file.settings = { 'ATTRIBUTES' => %w[CodeSignOnCopy RemoveHeadersOnCopy] }

data_reference = project.objects.grep(Xcodeproj::Project::Object::PBXFileReference).find do |reference|
  reference.path == UNITY_DATA_RELATIVE
end
unless data_reference
  data_reference = project.new(Xcodeproj::Project::Object::PBXFileReference)
  data_reference.name = 'Data'
  data_reference.path = UNITY_DATA_RELATIVE
  data_reference.source_tree = '<group>'
  data_reference.last_known_file_type = 'folder'
  project.main_group << data_reference
end
app_target.resources_build_phase.add_file_reference(data_reference, true)

source_paths = [
  'Integration/TrainUnityFrameworkHost.mm',
  'Integration/UnityRailMapView.swift'
]
source_paths.each do |source_path|
  reference = app_group.files.find { |file| file.path == source_path }
  reference ||= app_group.new_file(source_path)
  app_target.source_build_phase.add_file_reference(reference, true)
end

header_paths = [
  'Integration/TrainUnityFrameworkHost.h',
  'Integration/TaptionTrain-Bridging-Header.h'
]
header_paths.each do |header_path|
  app_group.new_file(header_path) unless app_group.files.any? { |file| file.path == header_path }
end

app_target.build_configurations.each do |configuration|
  settings = configuration.build_settings
  settings['SWIFT_OBJC_BRIDGING_HEADER'] = 'TaptionTrain/Integration/TaptionTrain-Bridging-Header.h'
  settings['FRAMEWORK_SEARCH_PATHS'] = ['$(inherited)', '$(BUILT_PRODUCTS_DIR)']
  settings['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks']
  settings['ENABLE_BITCODE'] = 'NO'
  settings['CLANG_CXX_LANGUAGE_STANDARD'] = 'gnu++17'
end

project.save
puts 'PASS: TaptionTrain now links the matched UnityFramework and Data export.'
