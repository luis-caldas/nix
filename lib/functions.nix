{ lib, ... }:

{

  nixpkgs.overlays = [
    (_final: prev: {
      functions = (prev.functions or {}) // {

        # Generate links for immediate directory entries
        listCreateLinks = directorySource: directoryDest:
          lib.mapAttrs' (name: _: lib.nameValuePair
            "${directoryDest}/${name}"
            { source = directorySource + "/" + name; }
          ) (builtins.readDir directorySource);

        # Capitalise the first character of each space separated word
        capitaliseString = inputString:
          lib.concatStringsSep " " (map (word: let
            characters = lib.stringToCharacters word;
          in
            lib.toUpper (builtins.head characters)
            + lib.concatStrings (builtins.tail characters)
          ) (lib.splitString " " inputString));

        # Generate a deterministic MAC address while preserving the prefix
        spoofMAC = hostname: number: start: let
          hashed = builtins.substring 0 6
            (builtins.hashString "sha256" "${hostname}${builtins.toString number}");
          prefix = builtins.substring 0 8 start;
        in
          "${prefix}:${builtins.substring 0 2 hashed}:${builtins.substring 2 2 hashed}:${builtins.substring 4 2 hashed}";

        # Validate unquoted desktop entry arguments and escape literal percent signs
        validate = value:
          if builtins.match "[a-zA-Z0-9._/:=,+@%-]+" value != null
          then builtins.replaceStrings ["%"] ["%%"] value
          else throw "Invalid desktop entry value: ${value}";

      };
    })
  ];

}