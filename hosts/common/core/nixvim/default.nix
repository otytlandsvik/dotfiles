{ pkgs, config, ... }:
let
  # Build the latest fsharp grammar, and its queries
  fsharp-grammar =
    (pkgs.tree-sitter.buildGrammar {
      language = "fsharp";
      location = "fsharp";
      version = "0.3.0+rev=5247ecf";
      src = pkgs.fetchFromGitHub {
        owner = "ionide";
        repo = "tree-sitter-fsharp";
        rev = "5247ecf5aec807b02eab48377206d816485ac95c";
        hash = "sha256-fSHNhZivJIjFaTHoxNLu6XnaO2UyHQVbnFRP0sq3q1o=";
      };
      meta.homepage = "https://github.com/ionide/tree-sitter-fsharp";
    }).overrideAttrs
      {
        # NOTE: We override the installPhase in order to place the queries under
        # queries/fsharp, so we can later add it to the nvim runtimepath.
        installPhase = ''
          runHook preInstall
          mkdir -p $out/queries/fsharp
          if [[ -d ../queries ]]; then
            cp ../queries/*.scm $out/queries/fsharp
          fi
          mv parser $out/
          runHook postInstall
        '';
      };
in
{
  imports = [ ./keymaps.nix ];

  # Set colorscheme through nixvim instead
  stylix.targets.nixvim.enable = false;

  programs.nixvim = {
    enable = true;
    enableMan = true;
    defaultEditor = true;

    clipboard.register = "unnamedplus"; # Use system clipboard

    colorschemes.catppuccin.enable = true;

    opts = {
      number = true; # Absolute line number on current line
      relativenumber = true; # Relative line numbers
      autoread = true; # Reload files changed outside vim
      lazyredraw = true; # Redraw lazily
      wrap = false; # Don't wrap lines by default
      scrolloff = 5; # Show a few lines of context around cursor
      swapfile = false; # Don't create a swapfile if closed without saving
      cursorline = true; # Highlight the current line

      # Indentation
      # autoindent = true;
      smartindent = true; # Insert indents automatically
      # smarttab = true;
      shiftwidth = 4; # Size of an indent
      shiftround = true; # Round indent to multiple of shitfwidth
      softtabstop = 4; # Number of spaces to insert on <Tab>
      expandtab = true; # Use spaces instead of tabs
    };

    # Set leader key to space
    globals.mapleader = " ";

    # Language server providers
    lsp = {
      # Workaround for https://github.com/ionide/FsAutoComplete/issues/1534
      onAttach = "client.server_capabilities.semanticTokensProvider = nil";
      # inlayHints = true;
      servers = {
        # Nix
        nixd.enable = true;

        # F#
        fsautocomplete = {
          enable = true;
          # Suffix onto PATH so a devshell's fsautocomplete takes precedence
          packageFallback = true;
          config = {
            settings.FSharp = {
              TooltipShowDocumentationLink = false;
            };
          };
        };

        # Dockerfile
        dockerls.enable = true;

        # Helm
        helm_ls.enable = true;

        # js/ts
        ts_ls.enable = true;

        # CSS
        cssls.enable = true;

        # golang
        gopls.enable = true;

        # C/C++
        clangd.enable = true;

        # Python
        pyright.enable = true;

        # Typst
        tinymist = {
          enable = true;
        };

        # Rust
        rust_analyzer = {
          enable = true;
        };

        # Zig
        zls.enable = true;
      };

      keymaps = [
        {
          key = "K";
          lspBufAction = "hover";
        }
        {
          key = "gd";
          lspBufAction = "definition";
        }
        {
          key = "gr";
          lspBufAction = "references";
        }
      ];

    };

    ############### Plugins ###############
    plugins = {

      # Sensible default config for all lsp servers
      lspconfig.enable = true;

      # Completion engine
      cmp-nvim-lsp.enable = true;
      cmp-path.enable = true;
      cmp-buffer.enable = true;
      cmp_luasnip.enable = true;

      cmp = {
        enable = true;
        autoEnableSources = true;

        settings = {
          sources = [
            { name = "nvim_lsp"; }
            { name = "path"; }
            { name = "buffer"; }
            { name = "luasnip"; }
          ];
          mapping = {
            "<CR>" = builtins.readFile ./lua/cmp/cr.lua;
            "<Up>" = builtins.readFile ./lua/cmp/up.lua;
            "<Down>" = builtins.readFile ./lua/cmp/down.lua;
            "<Tab>" = builtins.readFile ./lua/cmp/tab.lua;
          };
        };
      };

      # Status bar
      lualine.enable = true;

      # Bufferline (showing open buffers)
      bufferline = {
        enable = true;
        settings.options.diagnostics = "nvim_lsp"; # Show lsp warnings
      };

      # Welcome screen
      alpha = {
        enable = true;
        settings.layout = [
          {
            type = "padding";
            val = 2;
          }
          {
            opts = {
              hl = "Type";
              position = "center";
            };
            type = "text";
            val = [
              "                                                                       "
              "                                                                    "
              "       ████ ██████   ██     █████      ██                     "
              "      ███████████              █████                             "
              "      █████████  ██████       ████████ ███   ███████████   "
              "     █████████  ███    █ █ ████████ █████ ██████████████   "
              "    █████████  ███      ███   ███████ █████ █████ ████ █████   "
              "  ███████████ ███       ███    ██████ █████ █████ ████ █████  "
              " ██████  ████████████  █ █    ████ █████ █████ ████ ██████ "
              "                                                                       "
            ];
          }
          {
            type = "padding";
            val = 2;
          }
          {
            type = "group";
            val =
              let
                mkButton = val: cmd: shortcut: {
                  type = "button";
                  inherit val;
                  opts = {
                    inherit shortcut;
                    hl = "Operator";
                    keymap = [
                      "n"
                      shortcut
                      cmd
                      { }
                    ];
                    position = "center";
                    cursor = 2;
                    width = 40;
                    align_shortcut = "right";
                    hl_shortcut = "Keyword";
                  };
                };
              in
              [
                (mkButton " New File" "<CMD>ene<CR>" "n")
                (mkButton " Find File" "<CMD>lua require('telescope.builtin').find_files()<CR>" "f")
                (mkButton " Live Grep" "<CMD>lua require('telescope.builtin').live_grep()<CR>" "g")
                (mkButton " Quit Neovim" "<CMD>qa<CR>" "q")
              ];
          }
          {
            type = "padding";
            val = 2;
          }
          {
            opts = {
              hl = "String";
              position = "center";
            };
            type = "text";
            val = "Sweet nixified neovim 󰓠";
          }
        ];
      };

      # Filetree viewer
      neo-tree = {
        enable = true;
        settings = {
          closeIfLastWindow = true;
          buffers.followCurrentFile.enabled = true;
        };
      };

      # File search
      telescope = {
        enable = true;
        extensions.fzy-native.enable = true;
        # NOTE: Keymaps are simply remapped to "<cmd>Telescope <action><CR>"
        keymaps = {
          "<leader>ff" = {
            options.desc = "Find files";
            action = "find_files";
          };
          "<leader>fh" = {
            options.desc = "Find hidden files";
            action = "find_files hidden=true";
          };
          "<leader>fg" = {
            options.desc = "Find with grep";
            action = "live_grep";
          };
          "<leader>fb" = {
            options.desc = "Find buffers";
            action = "buffers";
          };
          "<leader>fc" = {
            options.desc = "Find commands";
            action = "commands";
          };
          "<leader>fj" = {
            options.desc = "Find in jumplist";
            action = "jumplist";
          };
          "<leader>fk" = {
            options.desc = "Find keymap";
            action = "keymaps";
          };
        };
        extensions = {
          fzf-native.enable = true;
          media-files.enable = true;
        };
      };

      # Treesitter
      treesitter = {
        enable = true;
        settings = {
          highlight.enable = true;
        };
        nixvimInjections = true;
        languageRegister.fsharp = "fsharp";

        grammarPackages =
          with config.programs.nixvim.plugins.treesitter.package.builtGrammars;
          [
            bash
            bibtex
            c_sharp
            cue
            cpp
            css
            csv
            dockerfile
            fish
            git_rebase
            gitattributes
            gitignore
            go
            haskell
            html
            javascript
            json
            latex
            lua
            make
            markdown
            markdown_inline
            nix
            python
            rust
            toml
            typescript
            typst
            yaml
            xml
            zig
          ]
          ++ [ fsharp-grammar ];
      };

      # Sticky function signatures / scope context
      treesitter-context.enable = true;

      # Keymap popup suggestions
      which-key.enable = true;

      # Formatting
      conform-nvim = {
        enable = true;

        settings = {

          # format_on_save = builtins.readFile ./lua/formatOnSave.lua;

          formatters_by_ft = {
            nix = [ "nixfmt" ];
            lua = [ "stylua" ];
            python = [
              "isort"
              "black"
            ];
            javascript = [ "prettierd" ];
            typescript = [ "prettierd" ];
            javascriptreact = [ "prettierd" ];
            typescriptreact = [ "prettierd" ];
            css = [ "prettierd" ];
            html = [ "prettierd" ];
            json = [ "prettierd" ];
            yaml = [ "prettierd" ];
            markdown = [ "prettierd" ];
            go = [
              "goimports-reviser"
              "gofumpt"
            ];
          };
        };
      };

      # Various QOL improvement plugins
      snacks = {
        enable = true;
        settings = {
          # Prevent LSP and Treesitter from attaching when opening very large files
          bigfile.enabled = true;
          # Delete buffers without affecting window layout
          bufdelete.enabled = true;
          # Git utilities (git blame line)
          git.enabled = true;
          # Go to commit in browser
          gitbrowse.enabled = true;
          # Show indent lines and scopes using treesitter
          indent = {
            enabled = true;
            animate.duration = {
              step = 10;
              total = 250;
            };
          };
          # Draw file before loading plugins
          quickfile.enabled = true;
          # Smooth scrolling
          scroll = {
            enabled = true;
            animate = {
              duration = {
                step = 15;
                total = 50;
              };
              easing = "linear";
            };
          };
        };
      };

      # Highlight todo comments
      todo-comments.enable = true;

      # Automatically pair braces, etc
      # TODO: Add rules to properly handle pairing braces composed
      # with multiple characters, like ```...```
      nvim-autopairs = {
        enable = true;
      };

      # Git diff signs on sidebar
      gitsigns.enable = true;

      # Git in nvim
      fugitive.enable = true;

      # Highlight other uses of word under cursor
      illuminate.enable = true;

      # Surround words/lines
      # FIXME: For some reason, dx and cx are not working...
      nvim-surround = {
        enable = true;
        # settings.keymaps = {
        #   insert = "<C-g>x";
        #   insert_line = "<C-g>X";
        #   normal = "yx";
        #   normal_cur = "yxx";
        #   normal_line = "yX";
        #   normal_cur_line = "yXX";
        #   visual = "x";
        #   visual_line = "X";
        #   delete = "dx";
        #   change = "cx";
        #   change_line = "cX";
        # };
      };

      # Icons
      web-devicons.enable = true;

      # Preview markdown in the browser
      markdown-preview.enable = true;

      # Synchronize pane navigation with tmux
      tmux-navigator.enable = true;

      # vimium-like jumping
      leap = {
        enable = true;
      };

      # Typst plugin
      typst-vim = {
        enable = true;
        settings = {
          pdf_viewer = "evince";
        };
      };
    };

    # Packages that are required by plugins, like formatters
    extraPackages = with pkgs; [
      nixfmt
      prettierd
      stylua
      isort
      black
      goimports-reviser
      gofumpt
    ];

    # Autocommands
    autoCmd =
      let
        mkFileTypeCmd = pattern: command: {
          event = [
            "BufEnter"
            "BufWinEnter"
          ];
          pattern = pattern;
          command = command;
        };
      in
      [
        (mkFileTypeCmd [ "*.nix" ] "setlocal shiftwidth=2 softtabstop=2")
        # Set wrapping and spell checking for typst files
        (mkFileTypeCmd [ "*.typ" ] "setlocal wrap linebreak spell spelllang=en_us")
        (mkFileTypeCmd [ "*.fs" ] "setlocal commentstring=//\\ %s")
      ];

    # NOTE: We prepend the fsharp-grammar path to the runtimepath here, so its queries
    # (which we correctly placed under queries/fsharp earlier) take precedence over
    # the default nvim-treesitter queries, which are outdated.
    extraConfigLua =
      "${builtins.readFile ./lua/extraConfig.lua}" + "\n" + "vim.opt.rtp:prepend('${fsharp-grammar}')";

    # Fsharp indentation config from ionide-vim
    extraFiles."indent/fsharp.vim".source = ./vimscript/indentFsharp.vim;
  };
}
