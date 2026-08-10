" Vim syntax file
" Language: Panos
" Источник ключевых слов: zig/core/token.zig::lookupKeyword — держать в
" синхроне при добавлении новых слов языка.

if exists('b:current_syntax')
  finish
endif

syntax keyword panosKeyword пер конст функ возврат конец как запусти
syntax keyword panosConditional если тогда иначе выбор ожидание
syntax keyword panosRepeat пока цикл для в продолжить прервать
syntax keyword panosOperatorWord и или не
syntax keyword panosStructure тип структура интерфейс реализация перечисление ff_структура
syntax keyword panosInclude импорт экспорт
syntax keyword panosForeign внешний
syntax keyword panosBoolean истина ложь

" Заглавная кириллическая буква в начале идентификатора — соглашение
" panos для типов/конструкторов (Число/Строка/Массив/Соответствие,
" Опция/Результат из прелюдии, Есть/Нет/Успех/Неудача — тоже варианты
" Опции/Результата, пользовательские структуры/enum/варианты). Один
" паттерн вместо перечисления каждого builtin-типа отдельно — тот же
" список никогда не устареет при добавлении нового типа в prelude.zig.
syntax match panosType "\v<[А-ЯЁ][А-Яа-яЁё0-9_]*>"

" Имя функции сразу после "функ" — до списка параметров.
syntax match panosFunctionName "\v(функ\s+)@<=[а-яёА-ЯЁ_][А-Яа-яЁё0-9_]*"

syntax match panosNumber "\v<\d+(\.\d+)?>"

" << / >> / == / <> / <= / >= до однобуквенных операторов — иначе более
" короткие альтернативы перехватывают первые символы двухсимвольных.
"
" ВАЖНО: этот match должен идти РАНЬШЕ panosComment/panosString в файле —
" при совпадении стартовой позиции у нескольких match/region Vim отдаёт
" приоритет ПОСЛЕДНЕМУ определению (см. :help :syn-priority), а "/" у
" panosOperator и "//" у panosComment стартуют на одном и том же
" символе — без этого порядка комментарии подсвечивались бы как
" Operator, что и обнаружилось живым тестом.
syntax match panosOperator "\v(\<\<|\>\>|\=\=|\<\>|\<\=|\>\=|[+\-*/%<>=&|^~])"

syntax region panosString start=+"+ skip=+\\\\\|\\"+ end=+"+ contains=panosStringEscape
syntax match panosStringEscape "\\[ntr\"\\]" contained

syntax match panosComment "//.*$" contains=@Spell

highlight default link panosKeyword       Keyword
highlight default link panosConditional   Conditional
highlight default link panosRepeat        Repeat
highlight default link panosOperatorWord  Keyword
highlight default link panosStructure     StorageClass
highlight default link panosInclude       Include
highlight default link panosForeign       StorageClass
highlight default link panosBoolean       Boolean
highlight default link panosType          Type
highlight default link panosFunctionName  Function
highlight default link panosComment       Comment
highlight default link panosString        String
highlight default link panosStringEscape  SpecialChar
highlight default link panosNumber        Number
highlight default link panosOperator      Operator

let b:current_syntax = 'panos'
