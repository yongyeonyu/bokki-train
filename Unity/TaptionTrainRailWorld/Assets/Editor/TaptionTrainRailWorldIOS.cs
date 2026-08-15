using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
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
