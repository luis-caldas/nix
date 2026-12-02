{ pkgs, lib, config, ... }@args:

{

  nixpkgs.overlays = [
    (_final: prev: {
      functions = (prev.functions or {}) // {

        container = rec {

          # Convert environment values using string coercion rules
          fixEnvironment = builtins.mapAttrs (_: builtins.toString);

          # Import projects and apply shared container settings
          projects = path: shared: let

            names = map (lib.removeSuffix ".nix") (
              builtins.attrNames (lib.filterAttrs
                (name: type:
                  type == "regular"
                  && lib.hasSuffix ".nix" name
                  && name != "default.nix")
                (builtins.readDir path))
            );

            prepareService = name: value: value // {

              # These settings override project level service settings
              service = value.service // {
                restart = "on-failure:32";
                container_name = name;
              };

              # Explicit raw service settings override these defaults
              out = (value.out or {}) // {
                service = (if value ? build then
                  { init = true; }
                else
                  { pull_policy = "always"; }
                ) // (value.out.service or {});
              };
            };

          in
            lib.genAttrs names (name: let
              imported = import (path + "/${name}.nix")
                (args // { inherit shared; });
            in {
              serviceName = name;
              settings = imported // {
                services = builtins.mapAttrs prepareService imported.services;
              };
            });

          # Resolve external networks and configure systemd restart policies.
          createDependencies = projects: let

            # Classify networks as native or external
            networksByType = external: project:
              builtins.attrNames (lib.filterAttrs
                (_: network: ((network.external or false) == true) == external)
                (project.settings.networks or {}));

            # Ensure each native network belongs to exactly one project
            owners = lib.zipAttrsWith (network: names:
              if builtins.length names == 1 then
                builtins.head names
              else
                throw "Network '${network}' has multiple owners: ${lib.concatStringsSep ", " names}"
            ) (lib.mapAttrsToList (name: project:
              lib.genAttrs (networksByType false project) (_: name)
            ) projects);

            # Resolve external networks to their owning projects
            dependencies = lib.mapAttrs (name: project:
              lib.unique (map (network:
                owners.${network} or
                  (throw "Project '${name}' requires unowned network '${network}'")
              ) (networksByType true project))
            ) projects;

            # Detect circular project dependencies
            dependencyOrder = lib.toposort
              (before: after: builtins.elem before dependencies.${after})
              (builtins.attrNames projects);

            serviceData = {
              unitConfig = {
                StartLimitBurst = 10;
                StartLimitInterval = 2 * 60 * 60;
              };
              serviceConfig = {
                Restart = "on-failure";
                RestartSec = 10;
                RestartSteps = 5;
                RestartMaxDelaySec = 2 * 60;
              };
            };

          in
          # Validate ownership and dependencies before generating systemd units
          builtins.deepSeq owners (
            builtins.deepSeq dependencies (
              if dependencyOrder ? cycle then
                throw "Circular container dependencies: ${lib.concatStringsSep " -> " dependencyOrder.cycle}"
              else
                lib.mapAttrs (_: required:
                  serviceData // lib.optionalAttrs (required != []) rec {
                    requires = map (name: "${name}.service") required;
                    after = requires;
                    partOf = requires;
                  }
                ) dependencies
            )
          );

          # Generate names recursively flattening lists named after the
          # simplifier and omitting it from the immediate parent or final name
          createNames = {
            dataIn,
            simplifierIn ? "app",
            previousPath ? []
          }:
            lib.concatMapAttrs (name: value: let

              currentPath = previousPath ++ [ name ];

              parentPath =
                if name == simplifierIn
                then previousPath
                else currentPath;

              names = lib.genAttrs value (item:
                lib.concatStringsSep "-"
                  (parentPath ++ lib.optional (item != simplifierIn) item));

            in
              if builtins.isAttrs value then {
                ${name} = createNames {
                  dataIn = value;
                  inherit simplifierIn;
                  previousPath = currentPath;
                };
              } else if builtins.isList value then
                if name == simplifierIn
                then names
                else { ${name} = names; }
              else
                throw "Expected a set or list at ${lib.concatStringsSep "." currentPath}"
            ) dataIn;

          # Generate native Arion network definitions.
          populateNetworks = names:
            lib.genAttrs names (name: { inherit name; });

          # Generate external Arion network definitions.
          generateExternalNetworks = names:
            lib.genAttrs names (_: { external = true; });

        };

      };
    })
  ];

}