
%option noyywrap nodefault
%x STR

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int line_no = 1, start_line = 1;
static FILE *tokens, *errors;

static int keywords = 0;
static int identifiers = 0;
static int numbers = 0;
static int strings_chars = 0;
static int bool_consts = 0;
static int operators = 0;
static int punctuation = 0;
static int comments = 0;
static int lexical_errors = 0;

static char strbuf[8192];
static size_t slen = 0;
static int str_visible = 0;
static int str_bad_escape = 0;
static int str_overflow = 0;

static void token(
    const char *kind,
    const char *lexeme,
    const char *attr,
    int group
) {
    fprintf(tokens, "Line %d: %s -> %s%s\n",
        line_no, kind, lexeme, attr ? attr : "");

    switch (group) {
        case 1: keywords++; break;
        case 2: identifiers++; break;
        case 3: numbers++; break;
        case 4: strings_chars++; break;
        case 5: bool_consts++; break;
        case 6: operators++; break;
        case 7: punctuation++; break;
    }
}

static void err_at(
    int line,
    const char *reason,
    const char *lexeme
) {
    fprintf(errors, "Line %d: ERROR -> %s: %s\n",
        line, reason, lexeme);
    lexical_errors++;
}

static void append_str(const char *p, size_t n) {
    if (!str_overflow && slen + n < sizeof(strbuf)) {
        memcpy(strbuf + slen, p, n);
        slen += n;
        strbuf[slen] = '\0';
    } else {
        str_overflow = 1;
        strbuf[sizeof(strbuf)-1] = '\0';
    }
}

static int char_valid(const char *s) {
    size_t n = strlen(s);

    if (n < 3 || s[0] != '\'' || s[n-1] != '\'')
        return 0;

    if (n == 3 && s[1] != '\\')
        return 1;

    if (n == 4 && s[1] == '\\' &&
        strchr("nt\\'\"", s[2]))
        return 1;

    return 0;
}
%}

INTEGER     [0-9]+
SCI         [0-9]+(\.[0-9]+)?[eE][+-]?[0-9]+   
IDENT       Mu[A-Za-z0-9]*_[A-Za-z0-9_]*
WORD        [A-Za-z_][A-Za-z0-9_]*

%%

[ \t\r]+                       ;
\n                             { line_no++; }

"//"[^\n]*                    { comments++; }
"@@"[^\n]*                    { comments++; }

"func"|"let"|"if"|"else"|"while"|"for"|"return"|"print"|"agar"|"warna"|"dohrao"|"likho"|"muhammad$"|"muhammad@"|"roll005"|"usman#" {
    token("KEYWORD", yytext, NULL, 1);
}

"haan$"|"nahin$" {
    token("BOOLEAN", yytext, NULL, 5);
}

"MAX@"|"PI#" {
    token("CONSTANT", yytext, NULL, 5);
}

"<=>"|":="|">="|"&&"|"+" {
    token("OPERATOR", yytext, NULL, 6);
}

"("|")"|"{"|"}"|";"|"," {
    token("PUNCTUATION", yytext, NULL, 7);
}

"\"" {
    BEGIN(STR);
    start_line = line_no;
    slen = 0;
    strbuf[0] = '\0';
    str_visible = 0;
    str_bad_escape = 0;
    str_overflow = 0;
    append_str("\"", 1);
}

<STR>\\[^\n] {
    append_str(yytext, yyleng);
    str_visible++;

    if (!strchr("nt\"\\", yytext[1]))
        str_bad_escape = 1;
}

<STR>[^\\\"\n]+ {
    append_str(yytext, yyleng);
    str_visible += (int)yyleng;
}

<STR>"\"" {
    append_str("\"", 1);

    if (str_overflow) {
        err_at(start_line, "String too long", strbuf);
    }
    else if (str_bad_escape) {
        err_at(start_line, "Invalid escape sequence", strbuf);
    }
    else if (str_visible < 4) {
        err_at(start_line, "String shorter than 4 characters", strbuf);
    }
    else {
        char attr[64];

        snprintf(attr, sizeof(attr),
            " [Length=%d]", str_visible);

        fprintf(tokens, "Line %d: STRING -> %s%s\n",
            start_line, strbuf, attr);

        strings_chars++;
    }

    BEGIN(INITIAL);
}

<STR>\\ {
    append_str(yytext, yyleng);
    str_bad_escape = 1;
}

<STR>\n {
    err_at(start_line, "Unterminated string", strbuf);
    line_no++;
    BEGIN(INITIAL);
}

<STR><<EOF>> {
    err_at(start_line, "Unterminated string", strbuf);
    BEGIN(INITIAL);
}

"'"([^'\\\n]|\\[^\n])*"'" {
    if (char_valid(yytext)) {
        token("CHARACTER", yytext, " [Length=1]", 4);
    }
    else {
        err_at(line_no, "Invalid character literal", yytext);
    }
}

"'"[^'\n]* {
    err_at(line_no,
        "Invalid or unterminated character literal",
        yytext);
}

{SCI} {
    token("SCIENTIFIC", yytext, NULL, 3);
}

[0-9]+(\.[0-9]*)?[eE][+-]?[A-Za-z0-9_]* {
    err_at(line_no, "Malformed scientific number", yytext);
}

[0-9]+\.[0-9.]* {
    err_at(line_no,
        "Malformed or unsupported decimal number", yytext);
}

[0-9]+[A-Za-z_][A-Za-z0-9_]* {
    err_at(line_no, "Malformed number", yytext);
}

{INTEGER} {
    char attr[80];
    snprintf(attr, sizeof(attr), " [Value=%s]", yytext);
    token("INTEGER", yytext, attr, 3);
}

{IDENT} {
    char attr[48];
    snprintf(attr, sizeof(attr),
        " [Length=%zu]", strlen(yytext));
    token("IDENTIFIER", yytext, attr, 2);
}

{WORD} {
    err_at(line_no, "Invalid identifier pattern", yytext);
}

":"|">"|"<"|"="|"&"|"!"|"%" {
    err_at(line_no,
        "Incomplete or invalid operator", yytext);
}

. {
    err_at(line_no, "Unknown symbol", yytext);
}

%%

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s input.txt\n", argv[0]);
        return 1;
    }

    yyin = fopen(argv[1], "r");

    if (!yyin) {
        perror(argv[1]);
        return 1;
    }

    tokens = fopen("tokens.txt", "w");
    errors = fopen("errors.txt", "w");

    if (!tokens || !errors) {
        perror("output");
        fclose(yyin);
        if (tokens) fclose(tokens);
        if (errors) fclose(errors);
        return 1;
    }

    yylex();

    fclose(yyin);
    fclose(tokens);
    fclose(errors);

    FILE *f = fopen("summary.txt", "w");

    if (!f) {
        perror("summary.txt");
        return 1;
    }

    fprintf(f,
        "MuLex lexical analysis summary (%s)\n",
        argv[1]);

    fprintf(f,
        "Keywords: %d\n"
        "Identifiers: %d\n"
        "Numeric literals: %d\n"
        "String/character literals: %d\n"
        "Boolean literals/constants: %d\n"
        "Operators: %d\n"
        "Punctuations: %d\n"
        "Comments ignored: %d\n"
        "Lexical errors: %d\n",
        keywords,
        identifiers,
        numbers,
        strings_chars,
        bool_consts,
        operators,
        punctuation,
        comments,
        lexical_errors
    );

    fclose(f);

    printf(
        "Scan complete: %d lexical error(s). "
        "See tokens.txt, errors.txt, summary.txt\n",
        lexical_errors
    );

    return 0;
}
