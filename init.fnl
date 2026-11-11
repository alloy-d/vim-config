;; vim: set foldmethod=marker:

;;; Basics {{{

(vim.cmd.runtime :colemak.vim)
(vim.cmd.runtime :statusline.lua)

(tset vim.g :maplocalleader ",")

(vim.keymap.set :n "<C-w>%" "<cmd>vsplit<cr>")
(vim.keymap.set :n "<C-w>\"" "<cmd>split<cr>") 

(vim.keymap.set :n "<leader><space>" vim.cmd.nohlsearch)
(vim.keymap.set :n "<F4>" vim.cmd.qa)

(vim.keymap.set :v "<leader>y" "\"+y")  ; yank to clipboard

;; Show relative numbers, making it easier to jump up and down.
;; But also show the absolute number of the current line.
(tset vim.o :relativenumber true)
(tset vim.o :number true)

;; Open splits to the right and below, like tmux does.
(tset vim.o :splitright true)
(tset vim.o :splitbelow true)

;; Make search case-insensitive by default if the pattern contains
;; only lower-case characters.
(tset vim.o :ignorecase true)
(tset vim.o :smartcase true)

(tset vim.o :showmatch true)

;; When wrapping lines for display, don't break them in the middle of a word.
(tset vim.o :linebreak true)

;;; Formatting options {{{
(tset vim.o :textwidth 72)

(vim.opt.formatoptions:append :n) ; recognize numbered lists
(vim.opt.formatoptions:append :1) ; break before single-letter words
(vim.opt.formatoptions:append :o) ; in comment: comment leader on o or O
(vim.opt.formatoptions:append :r) ; in comment: comment leader on return

(tset vim.o :tabstop 2)
(tset vim.o :shiftwidth 2)
(tset vim.o :softtabstop 2)
(tset vim.o :expandtab true)
;; }}}

(vim.opt.wildignore:append
  ["*/.git/*"
   "*/.hg/*"
   "*/.svn/*"
   "*.so"
   "*/node_modules/*"])

(vim.opt.lispwords:append
  [;; Chicken
   "foreign-lambda"
   "foreign-lambda*"
   "module"

   ;; Fennel
   "accumulate"
   "collect"
   "icollect"
   "each"
   "with-open"
   ])

;; }}}

;;; UI stuff {{{

;; Mouse support prevents me from copying stuff anywhere in the window,
;; even in a different tmux pane.
(tset vim.o :mouse nil)

;; base16-shell [sic] manages ~/.vimrc_background, which tells vim to
;; use the same base24 colorscheme as everything else.
;;
;; I keep a bunch of base24 themes in ~/.local/share/base24,
;; so I just point the vim there to find the colorschemes.
(let [base24-setter (vim.fs.normalize "~/.vimrc_background")]
  (when (= 1 (vim.fn.filereadable base24-setter))
    (vim.opt.runtimepath:append "~/.local/share/base24/vim")
    (tset vim.g :base16colorspace 256) ; sic, base16
    (vim.cmd.source base24-setter)))

;; }}}

;;; tree-sitter {{{

; tree-sitter configuration has been refactored!
; I used to call setup with these interesting options that I haven't yet
; converted to the new config format (if they even exist there)
;
;      :highlight {:enable true
;                  ;; Enable traditional syntax here when languages
;                  ;; need a little help with indenting:
;                  :additional_vim_regex_highlighting [:fennel]}
;      :indent {:enable true
;               :disable [:fennel]}

(vim.api.nvim_create_autocmd
  :FileType
  {:pattern [:svelte :swift :tex]
   :callback #(vim.treesitter.start)})

;; }}}

;;; LSP & relatives {{{

;; TODO: set up global bindings for diagnostics?
;; (including moving the ones below?)

(vim.keymap.set :n "[d" vim.diagnostic.goto_prev {})
(vim.keymap.set :n "]d" vim.diagnostic.goto_next {})

(fn on-lsp-attach [ev]
  (tset vim :bo ev.buf :omnifunc "v:lua.vim.lsp.omnifunc")

  (let [opts {:buffer ev.buf}
        mappings {"gD" vim.lsp.buf.declaration
                  "gd" vim.lsp.buf.definition
                  "K" vim.lsp.buf.hover
                  "gi" vim.lsp.buf.implementation
                  "<C-k>" vim.lsp.buf.signature_help
                  "<localleader>D" vim.lsp.buf.type_definition
                  "<localleader>rn" vim.lsp.buf.rename
                  "<localleader>ca" vim.lsp.buf.code_action
                  "gr" vim.lsp.buf.references
                  "<localleader>df" vim.diagnostic.open_float
                  "<localleader>dq" vim.diagnostic.setloclist
                  "<localleader>lf" vim.lsp.buf.format}]
      (each [key function (pairs mappings)]
        (vim.keymap.set :n key function opts))))

(vim.api.nvim_create_autocmd
  :LspAttach
  {:group (vim.api.nvim_create_augroup :UserLspConfig {})
   :callback on-lsp-attach})

(let [mason (require :mason)
      mason-lspconfig (require :mason-lspconfig)]
  ;; Mason setup needs to happen before lspconfig setup.
  (mason.setup)
  (mason-lspconfig.setup
    {:automatic_enable false})
  (vim.lsp.enable :denols)
  (vim.lsp.enable :fennel_ls)
  (vim.lsp.enable :sourcekit)
  (vim.lsp.enable :svelte)
  ; (lspconfig.fennel_language_server.setup {})
  ; (lspconfig.fennel_ls.setup {})
  ; (lspconfig.lua_ls.setup {})
  ; (lspconfig.denols.setup
  ;   {:root_dir (lspconfig.util.root_pattern "deno.json" "deno.jsonc" "deno.lock")})
  ; (lspconfig.svelte.setup {})
  ; (lspconfig.ts_ls.setup
  ;   {:root_dir (lspconfig.util.root_pattern "package.json")
  ;    :single_file_support false})
  ; (lspconfig.eslint.setup
  ;   {:on-attach (fn [client buffer]
  ;                 (vim.notify "HEY ESLINT WAS ATTACHED")
  ;                 (vim.api.nvim_create_autocmd
  ;                   :BufWritePre {: buffer :command :EslintFixAll}))})
  )

(let [formatter (require :formatter)
      formatter-fish (require :formatter.filetypes.fish)]
  (formatter.setup
    {:filetype {:fish formatter-fish.fishindent}})

  (vim.keymap.set :n "<localleader>f" vim.cmd.Format {}))

(let [lint (require :lint)]
  (set lint.linters_by_ft
       {:fish [:fish]})

  (vim.api.nvim_create_autocmd
    :BufWritePost
    {:group (vim.api.nvim_create_augroup :UserLint {})
     :callback (fn [] (lint.try_lint))}))

;; }}}

;;; Various Plugins {{{

;; Conjure {{{2
(tset vim.g :conjure#log#wrap true)
(tset vim.g :conjure#filetypes [:clojure :fennel :janet])
(tset vim.g :conjure#filetype#fennel :conjure.client.fennel.stdio)
;; 2}}}

;; Oil {{{2
(let [oil (require :oil)]
  (oil.setup))
;; 2}}}

;; rainbow delimiters {{{2
(let [rainbow-delimiters (require :rainbow-delimiters)]
  (tset vim.g :rainbow_delimiters
        {:strategy {"" :rainbow-delimiters.strategy.global}
         :query {"" :rainbow-delimiters}}))
;; 2}}}

;; Seiya {{{
;; Makes some BG colors transparent.

(tset vim.g :seiya_auto_enable true)
(tset vim.g :seiya_target_highlights
      [:Normal
       :LineNr
       :SignColumn
       :CursorLineNr
       :VertSplit
       :NonText

       :ALEWarningSign
       :GitGutterAdd
       :GitGutterChange
       :GitGutterChangeDelete
       :GitGutterDelete])

;; }}}

;; telescope {{{2
(let [builtin (require :telescope.builtin)]
  (vim.keymap.set :n "<leader>ff" builtin.find_files {})
  (vim.keymap.set :n "<leader>fgf" builtin.git_files {})
  (vim.keymap.set :n "<leader>flg" builtin.live_grep {})
  (vim.keymap.set :n "<leader>b" builtin.buffers {})
  (vim.keymap.set :n "<leader>fh" builtin.help_tags {}))

(vim.keymap.set :n "<C-p>" (fn [] (vim.notify "Hey, you decided to use <leader>ff or <leader>fgf!")))
;; 2}}}

;; vim-sexp {{{2
(tset vim.g :sexp_filetypes "clojure,scheme,lisp,fennel,janet")
;; 2}}}

;; xcodebuild {{{2
(lambda binding [keys command description]
  "Produces arguments for passing to vim.keymap.set, binding <localleader>keys to execute :command in normal mode."
  [:n (.. "<localleader>" keys) (.. "<cmd>" command "<cr>") {:desc description}])

(let [xcodebuild (require :xcodebuild)
      local-keys [(binding "X" :XcodebuildPicker "Show Xcodebuild actions")
                  (binding "xf" :XcodebuildProjectManager "Show Xcode Project Manager actions")

                  (binding "xb" :XcodebuildBuild "Build Xcode project")
                  (binding "xB" :XcodebuildBuildForTesting "Build Xcode project for testing")
                  (binding "xr" :XcodebuildBuildRun "Build and run Xcode project")

                  (binding "xt" :XcodebuildTest "Run Xcode project tests")

                  (binding "xl" :XcodebuildToggleLogs "Toggle Xcode logs")

                  (binding "xd" :XcodebuildSelectDevice "Select Xcode target device")]]

  (xcodebuild.setup)

  (each [_ setting (ipairs local-keys)]
    (vim.keymap.set (unpack setting))))
;; 2}}}

;; }}}

;;; File type overrides {{{

(vim.filetype.add
  {:filename {:.envrc                     :sh
              :Appfile                    :ruby
              :apple-app-site-association :json
              :Brewfile                   :ruby
              :Gemfile                    :ruby
              :Fastfile                   :ruby
              :PULLREQ_EDITMSG            :markdown}

   :extension {:do      :bash
               :etlua   :etlua
               :fnlm    :fennel
               :tf      :terraform
               :tfvars  :terraform}})

(vim.api.nvim_create_autocmd
  :FileType
  {:pattern :sql
   :callback (fn []
               (set vim.bo.commentstring "-- %s"))})

;; Some things should not wrap!
(let [non-wrapping [:svelte :swift :terraform :toml]]
  (each [_ pattern (ipairs non-wrapping)]
    (vim.api.nvim_create_autocmd
      :FileType
      {: pattern
       :callback (fn [] ;; don't wrap text!
                   (vim.opt.formatoptions:remove :t))})))

;; Get heavy-handed with Swift indentation.
;; I'd expect editorconfig to handle this, but it doesn't do it
;; consistently.
(vim.api.nvim_create_autocmd
  :FileType
  {:pattern :swift
   :callback (fn []
               (set vim.bo.expandtab false)
               (set vim.bo.tabstop 4)
               (set vim.bo.shiftwidth 4)

               (vim.opt_local.cinkeys:remove "0#")
               (vim.opt_local.indentkeys:remove "0#"))})
;;; }}}
