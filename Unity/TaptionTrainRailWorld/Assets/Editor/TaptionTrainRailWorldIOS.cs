using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.iOS.Xcode;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.SceneManagement;

/// <summary>
/// Produces an iOS-as-a-Library export. The generated Xcode project, Data and
/// UnityFramework are one inseparable build unit and must never be copied from
/// Taption Tycoon or another Unity product.
/// </summary>
public static class TaptionTrainRailWorldIOS
{
    private const string BootstrapScenePath = "Assets/Scenes/RailWorld.unity";

    [MenuItem("Taption Train/Build iOS Library")]
    public static void BuildFromMenu()
    {
        Build(ResolveOutputPath());
    }

    public static void BuildFromCommandLine()
    {
        Build(ResolveOutputPath());
    }

    private static void Build(string outputPath)
    {
        outputPath = ValidateOutputPath(outputPath);
        EnsureBootstrapScene();
        EditorUserBuildSettings.SwitchActiveBuildTarget(BuildTargetGroup.iOS, BuildTarget.iOS);
        Directory.CreateDirectory(outputPath);

        var result = BuildPipeline.BuildPlayer(
            new[] { BootstrapScenePath },
            outputPath,
            BuildTarget.iOS,
            BuildOptions.None
        );

        if (result.summary.result != UnityEditor.Build.Reporting.BuildResult.Succeeded)
        {
            throw new BuildFailedException("Taption Train Unity iOS export failed: " + result.summary.result);
        }

        ApplyXcodeSigning(outputPath);
    }

    private static string ValidateOutputPath(string outputPath)
    {
        if (string.IsNullOrEmpty(outputPath))
        {
            throw new BuildFailedException("The iOS export output path is empty.");
        }

        var fullOutputPath = Path.GetFullPath(outputPath);
        var projectRoot = Path.GetFullPath(Path.Combine(Application.dataPath, ".."))
            .TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
        var buildsRoot = Path.Combine(projectRoot, "Builds") + Path.DirectorySeparatorChar;
        if (string.Equals(fullOutputPath, projectRoot, StringComparison.OrdinalIgnoreCase) ||
            (fullOutputPath.StartsWith(projectRoot + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase) &&
             !fullOutputPath.StartsWith(buildsRoot, StringComparison.OrdinalIgnoreCase)))
        {
            throw new BuildFailedException(
                "The iOS export must be outside the Unity source tree or under its ignored Builds directory: " +
                fullOutputPath
            );
        }

        if (Directory.Exists(fullOutputPath))
        {
            foreach (var entry in Directory.EnumerateFileSystemEntries(fullOutputPath))
            {
                throw new BuildFailedException("The iOS export output must be empty: " + fullOutputPath + " (found " + entry + ").");
            }
        }
        return fullOutputPath;
    }

    private static string ResolveOutputPath()
    {
        var arguments = Environment.GetCommandLineArgs();
        for (var index = 0; index < arguments.Length - 1; index++)
        {
            if (arguments[index] == "-taptionTrainOutput")
            {
                return Path.GetFullPath(arguments[index + 1]);
            }
        }

        throw new BuildFailedException(
            "Specify a clean export path with -taptionTrainOutput /absolute/path. " +
            "Do not export into the Taption Train source checkout."
        );
    }

    private static void ApplyXcodeSigning(string outputPath)
    {
        // Unity 6 correctly applies PlayerSettings to Unity-iPhone, but the
        // generated GameAssembly static-library target can still inherit an
        // empty team. Xcode then blocks a device build before the host app can
        // embed UnityFramework. Keep all generated targets aligned with the
        // team already configured in this Unity project.
        var teamID = PlayerSettings.iOS.appleDeveloperTeamID;
        if (string.IsNullOrWhiteSpace(teamID))
        {
            throw new BuildFailedException("Set PlayerSettings.iOS.appleDeveloperTeamID before exporting Unity for a device build.");
        }

        var projectPath = PBXProject.GetPBXProjectPath(outputPath);
        var project = new PBXProject();
        project.ReadFromFile(projectPath);
        var targetGuids = new[]
        {
            project.GetUnityMainTargetGuid(),
            project.GetUnityFrameworkTargetGuid(),
            project.TargetGuidByName("GameAssembly")
        };
        foreach (var targetGuid in targetGuids)
        {
            if (string.IsNullOrEmpty(targetGuid))
            {
                continue;
            }
            project.SetBuildProperty(targetGuid, "DEVELOPMENT_TEAM", teamID);
            project.SetBuildProperty(targetGuid, "CODE_SIGN_STYLE", "Automatic");
        }
        project.WriteToFile(projectPath);
    }

    private static void EnsureBootstrapScene()
    {
        if (File.Exists(BootstrapScenePath))
        {
            return;
        }

        Directory.CreateDirectory(Path.GetDirectoryName(BootstrapScenePath) ?? "Assets/Scenes");
        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var bridge = new GameObject("TaptionTrainRailWorldBridge");
        bridge.AddComponent<RailWorldBridge>();
        EditorSceneManager.SaveScene(scene, BootstrapScenePath);
    }
}
