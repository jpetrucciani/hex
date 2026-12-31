{ pkgs }:
let
  inherit (builtins) attrNames concatLists filter fromJSON head length listToAttrs readDir readFile;
  inherit (pkgs.lib) hasSuffix removeSuffix sort unique;

  helmRoot = ./helm;
  svcRoot = ./svc;
  helmDirEntries = readDir helmRoot;
  svcDirEntries = readDir svcRoot;

  baseK8sModules = [
    "addons"
    "aws"
    "cron"
    "helm"
    "gateway-api"
    "jobs"
    "namespaces"
    "nginx-ingress"
    "services"
    "storage"
    "svc"
    "tailscale"
  ];

  helmEntries = attrNames helmDirEntries;
  svcEntries = attrNames svcDirEntries;

  helmRelevantEntries = filter (name: (helmDirEntries.${name} == "directory") || (hasSuffix ".nix" name)) helmEntries;

  helmModules = unique (map (name: if hasSuffix ".nix" name then removeSuffix ".nix" name else name) helmRelevantEntries);
  svcModules = map (name: removeSuffix ".nix" name) (filter (name: hasSuffix ".nix" name) svcEntries);

  # Only the primary file defines a chart path and supplies latest.
  legacyFiles.grafana."tempo.json" = "tempo-old.json";

  mergeVersions = primary: legacy:
    let
      # listToAttrs keeps the first pin, so put the right-hand versionMap first.
      pins = map
        (version: {
          name = builtins.replaceStrings [ "." ] [ "-" ] version;
          value = version;
        })
        (primary ++ legacy);
      byPin = listToAttrs pins;
    in
    map (name: byPin.${name}) (unique (map (pin: pin.name) pins));

  versionDetails = dirPath: legacy: jsonFile:
    let
      readVersions = file: map (row: row.version) (fromJSON (readFile (dirPath + "/${file}")));
      primary = readVersions jsonFile;
      versions =
        if legacy ? ${jsonFile}
        then mergeVersions primary (readVersions legacy.${jsonFile})
        else primary;
    in
    {
      inherit versions;
      latest = if primary == [ ] then null else head primary;
      total = length versions;
    };

  helmVersioned =
    let
      dirs = filter (name: helmDirEntries.${name} == "directory") helmEntries;
      rows = concatLists (map
        (dir:
          let
            dirPath = helmRoot + "/${dir}";
            files = attrNames (readDir dirPath);
            legacy = legacyFiles.${dir} or { };
            secondaryFiles = builtins.attrValues legacy;
            jsonFiles = filter (name: hasSuffix ".json" name && !(builtins.elem name secondaryFiles)) files;
            oneVersionFile = length jsonFiles == 1;
          in
          map
            (jsonFile:
              let
                key = if oneVersionFile then "hex.k8s.${dir}" else "hex.k8s.${dir}.${removeSuffix ".json" jsonFile}";
              in
              {
                name = key;
                value = (versionDetails dirPath legacy jsonFile) // {
                  source = "hex/hex/k8s/helm/${dir}/${jsonFile}";
                };
              }
            )
            jsonFiles
        )
        dirs);
    in
    listToAttrs rows;
in
{
  k8s = {
    topLevelModules = sort builtins.lessThan (baseK8sModules ++ helmModules);
    inherit svcModules helmModules helmVersioned;
  };
}
