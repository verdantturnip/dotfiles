set nocompatible " disable compatibility to old-time vi
set showmatch " show matching brackets
set ignorecase " case insensitive search
set mouse=v " enable mouse support
set hlsearch " highlight search results
set incsearch " incremental search
set tabstop=4 " number of columns occupied by a tab
set softtabstop=4 " see multiple spaces as tabstops
set expandtab " converts tabs to white space
set shiftwidth=4 " width for autoindents
set autoindent " indent a new line the same amount as the line just typed
set number " add line numbers
set wildmode=longest,list " get bash-like tab completions
set cc=80 " set an 80 column border for good coding style
filetype plugin indent on " allow auto-indenting depending on file type
syntax on " enable syntax highlighting
set mouse=a " enable mouse click
set clipboard=unnamedplus " use system clipboard
set cursorline " highlight current cursorline
set ttyfast " speed up scrolling in Vim
set foldmethod=indent
set foldcolumn=2
set foldnestmax=1
set foldlevel=0
colorscheme retrobox "previously retrobox, and before that elflord

" initial setup of Lexplore layout
autocmd VimEnter * Lexplore " when entering VIM, start with Lexplore/netrw window open
autocmd TabEnter * if &filetype == 'netrw' | wincmd p | endif
autocmd TabLeave * if &filetype == 'netrw' | wincmd p | endif
let g:netrw_banner = 0         " remove noisy header
let g:netrw_liststyle = 3      " tree view
let g:netrw_winsize = 10	"set default window size for netrw


" definition of custom commands using 'leader' default to "\" key
" <leader>[ creates and cycles task status
" <leader>] creates and prompts for task tag choice
" <leader>c clears task status - wait is this real oh it is lol okay

nnoremap ge :Lexplore<CR>
nnoremap gE :vertical resize 15<CR>
nnoremap gg <C-w>w

nnoremap <leader>[ :call CycleTaskStatus()<CR>

function! CycleTaskStatus()
  let lnum = line('.')
  let l = getline(lnum)

  let ind = indent(lnum)
  if ind == 0 && lnum > 1
    let ind = indent(lnum - 1)
  endif
  let indentstr = repeat(' ', ind)

  if match(l, '^\s*\[[ox+]\]') == -1
    call setline(lnum, indentstr . '[o] [MISCX] - ' . substitute(l, '^\s*', '', ''))
    return
  endif

  " cycle status
  if l =~ '\[o\]'
    call setline(lnum, substitute(l, '\[o\]', '[x]', ''))
  elseif l =~ '\[x\]'
    call setline(lnum, substitute(l, '\[x\]', '[+]', ''))
  elseif l =~ '\[+\]'
    call setline(lnum, substitute(l, '\[+\]', '[o]', ''))
  endif
endfunction

let g:task_tags = ['MISC', 'SELF', 'MECH', 'ELEC', 'ADJU', 'LOGI', 'SAFE', 'COMP', 'QAQC', 'ISSU']

nnoremap <leader>] :call ChooseTaskTag()<CR>

function! ChooseTaskTag()
  let tags = get(g:, 'task_tags', ['MISC','SELF','MECH','ELEC','ADJU','LOGI','SAFE','COMP','QAQC', 'ISSU'])

  " numbered menu
  let menu = ['Select tag:']
  for i in range(len(tags))
    call add(menu, printf('%2d. %s', i + 1, tags[i]))
  endfor

  let choice = inputlist(menu)
  if choice <= 0 || choice > len(tags)
    return
  endif
  let tag = tags[choice - 1]

  let lnum = line('.')
  let l = getline(lnum)

  " fix indents
  let ind = indent(lnum)
  if ind == 0 && lnum > 1
    let ind = indent(lnum - 1)
  endif
  let indentstr = repeat(' ', ind)

  " if empty make entry
  if match(l, '^\s*\[[ox+]\]') == -1
    call setline(lnum, indentstr . '[o] [' . tag . '] - ' . substitute(l, '^\s*', '', ''))
    return
  endif

  let first = matchstrpos(l, '\[[^]]\+\]')
  let prefix = strpart(l, 0, first[2])
  let rest = strpart(l, first[2])

  if match(rest, '\[[^]]\+\]') != -1
    let newrest = substitute(rest, '\[[^]]\+\]', '[' . tag . ']', '')
    call setline(lnum, prefix . newrest)
  else
    call setline(lnum, prefix . ' [' . tag . '] ' . rest)
  endif
endfunction

nnoremap <leader>c :call ClearTaskMarkers()<CR>

function! ClearTaskMarkers()
  let lnum = line('.')
  let l = getline(lnum)

  let indent = matchstr(l, '^\s*')

  let cleaned = substitute(l, '^\s*\[[ox+]\]\s*\[[^]]\+\]\s*-\s*', '', '')

  call setline(lnum, indent . cleaned)
endfunction


" daily note functions
function! GetProjectInfo()
    return substitute(getline(2), '^\s*-\s*', '', '')
endfunction

function! GetTodayDate()
    return strftime("%m-%d-%y-") . toupper(strftime("%a"))
endfunction

nnoremap <leader>' :call InsertDayEntry()<CR>
function! InsertDayEntry()
    let l:project = GetProjectInfo()
    let l:date    = GetTodayDate()
    let l:header  = "## " . l:date . " " . l:project . " {"
    let l:lines   = [
        \ "",
        \ l:header,
        \ "\t--- Prior Notes",
        \ "\t--- Meeting Notes",
        \ "\t--- Tasks + Notes (Previous)",
        \ "\t--- Tasks + Notes (Current)",
        \ "}"
        \ ]
    call append(line("."), l:lines)
    execute "normal! " . (len(l:lines) - 4) . "j"
endfunction

nnoremap <leader>; :call RemoveEmptyDayEntry()<CR>
function! RemoveEmptyDayEntry()
    let l:current = line(".")
    let l:last    = line("$")

    let l:header_line = search('^\s*## \d\{2\}-\d\{2\}-\d\{2\}-', 'bnW')
    if l:header_line == 0
        echo "No day entry found."
        return
    endif

    let l:close_line = l:header_line
    while l:close_line <= l:last
        if getline(l:close_line) =~ '^}'
            break
        endif
        let l:close_line += 1
    endwhile

    let l:body_start = l:header_line + 1
    let l:body_end   = l:close_line - 1
    let l:dirty      = 0
    for l:lnum in range(l:body_start, l:body_end)
        let l:text = getline(l:lnum)
        if l:text !~ '^\s*$'
         \ && l:text !~ '^\t--- Prior Notes\s*$'
         \ && l:text !~ '^\t--- Meeting Notes\s*$'
         \ && l:text !~ '^\t--- Tasks + Notes (Previous)\s*$'
         \ && l:text !~ '^\t--- Tasks + Notes (Current)\s*$'
            let l:dirty = 1
            break
        endif
    endfor

    if l:dirty
        echo "Day entry is not empty — not removed."
        return
    endif

    let l:del_start = l:header_line > 1 ? l:header_line - 1 : l:header_line
    execute l:del_start . "," . l:close_line . "delete"
    echo "Empty day entry removed."
endfunction

set list
set listchars=lead:·,tab:>·

nnoremap <leader>= :call AddLastTag()<CR>
nnoremap <leader>- :call RemoveLastTag()<CR>

function! AddLastTag()
    let tags = get(g:, 'task_tags', ['MISC','SELF','MECH','ELEC','ADJU','LOGI','SAFE','COMP','QAQC','ISSU'])

    let menu = ['Add tag:']
    for i in range(len(tags))
        call add(menu, printf('%2d. %s', i + 1, tags[i]))
    endfor

    let choice = inputlist(menu)
    if choice <= 0 || choice > len(tags)
        return
    endif
    let tag = tags[choice - 1]

    let lnum = line('.')
    let l = getline(lnum)

    if l =~ '\[[^]]\+\]\s*\[[^]]\+\].*-'
        call setline(lnum, substitute(l, '\(\(\[[^]]\+\]\)\+\)\(\s*-\)', '\1 [' . tag . ']\3', ''))
    elseif l =~ '^\s*\[[ox+]\]\s*-'
        call setline(lnum, substitute(l, '\(\[[ox+]\]\)\(\s*-\)', '\1 [' . tag . ']\2', ''))
    else
        echo "No valid task line found."
    endif
endfunction

function! RemoveLastTag()
    let lnum = line('.')
    let l = getline(lnum)

    if l !~ '\[[^]]\+\].\{-}\[[^]]\+\]'
        echo "No trailing tag to remove."
        return
    endif

    let newl = substitute(l, '\s*\[[^]]\+\]\(\s*-\|$\)', '\1', '')
    call setline(lnum, newl)
endfunction
