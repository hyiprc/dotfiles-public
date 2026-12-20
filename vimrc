set encoding=utf-8
set ffs=unix
set nocompatible
set backspace=2
set viminfo=

"set term=xterm-256color
syntax on
silent! colorscheme grb256
set background=dark
"set t_Co=256

" highlight itrailing whitespace (two or more)
highlight EOLWS ctermbg=blue guibg=blue
autocmd Syntax * syn match EOLWS "\s\s\+$"

set ruler                 " show line/col in status bar
set sc                    " Case insensitive search
set hls                   " highlight search
set incsearch             " start search when typing
set showmatch             " highlight matching [],{},()

" for note files, reverse of gf
nmap gr :bN<CR>

" for note tags, search WORD under cursor and scroll
nnoremap & "syiW/<C-R>s<CR>zt


" --- fuzzy search ---
set wildmenu              " show file list
set path+=**              " recursive search 

" --- wrap text ---
set tw=79
" highlight chatacter at linewidth
match ErrorMsg '\%79v.'     " '\%79v.\+'
set fo-=tc
set comments=s1:/*,fb:*,ex:*/,://,b:#,:%,:XCOMM,n:>,fb:-
    " gqip                    wrap paragraph

" --- bullet point / list formatting ---
set fo+=n
set formatlistpat=^\\s*                     " Optional leading whitespace
set formatlistpat+=[                        " Start character class
set formatlistpat+=\\[({]\\?                " |  Optionally match opening punctuation
set formatlistpat+=\\(                      " |  Start group
set formatlistpat+=[0-9]\\+                 " |  |  Numbers
set formatlistpat+=\\\|                     " |  |  or
set formatlistpat+=[a-zA-Z]\\+              " |  |  Letters
set formatlistpat+=\\)                      " |  End group
set formatlistpat+=[\\]:.)}                 " |  Closing punctuation
set formatlistpat+=]                        " End character class
set formatlistpat+=\\s\\+                   " One or more spaces
set formatlistpat+=\\\|                     " or
set formatlistpat+=^\\s*[-–+o*•]\\s\\+      " Bullet points

" --- indent ---
filetype indent off
set nosmartindent
set expandtab
set softtabstop=4
set shiftwidth=4
autocmd FileType yaml setlocal ts=2 sts=2 sw=2 expandtab

" --- fold ---
highlight Folded ctermbg=black ctermfg=grey cterm=bold
set fillchars="fold: "
set foldmethod=indent
set foldlevelstart=1
set foldnestmax=1

" --- split ---
set splitright
set splitbelow
