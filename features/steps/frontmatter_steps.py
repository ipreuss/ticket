"""Steps for frontmatter-scoped writes: exact file bytes and injected failures.

The assertions compare raw bytes. They never go through the tool's own reader,
so a reader bug cannot hide a writer bug.
"""

import os
import shlex
import shutil
import subprocess
from pathlib import Path

from behave import given, then, use_step_matcher

from ticket_steps import create_plugin

use_step_matcher("re")


def ticket_file(context, ticket_id):
    return Path(context.test_dir) / '.tickets' / f'{ticket_id}.md'


def remember(context, ticket_id, data):
    if not hasattr(context, 'original_bytes'):
        context.original_bytes = {}
    context.original_bytes[ticket_id] = data


def write_ticket(context, ticket_id, data):
    path = ticket_file(context, ticket_id)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    remember(context, ticket_id, data)


@given(r'ticket file "(?P<ticket_id>[^"]+)" with exact content')
def step_exact_content(context, ticket_id):
    write_ticket(context, ticket_id, (context.text + '\n').encode())


@given(r'ticket file "(?P<ticket_id>[^"]+)" with CRLF content')
def step_crlf_content(context, ticket_id):
    write_ticket(context, ticket_id, (context.text + '\n').replace('\n', '\r\n').encode())


@given(r'ticket file "(?P<ticket_id>[^"]+)" with content lacking a final newline')
def step_no_final_newline(context, ticket_id):
    write_ticket(context, ticket_id, context.text.encode())


@given(r'ticket file "(?P<ticket_id>[^"]+)" has the byte 0xE9 for each "(?P<char>.)"')
def step_invalid_utf8(context, ticket_id, char):
    path = ticket_file(context, ticket_id)
    write_ticket(context, ticket_id, path.read_bytes().replace(char.encode(), b'\xe9'))


BLANKS = {'tab': b'\t', 'space': b' '}


@given(r'ticket file "(?P<ticket_id>[^"]+)" has a line with only a (?P<blank>tab|space) after "(?P<line>[^"]+)"')
def step_blank_line(context, ticket_id, blank, line):
    """behave strips trailing blanks from a text block, so the line is added here."""
    content = ticket_file(context, ticket_id).read_bytes()
    old = line.encode() + b'\n'
    assert content.count(old) == 1, f'{line!r} is not there exactly once'
    write_ticket(context, ticket_id, content.replace(old, old + BLANKS[blank] + b'\n'))


@then(r'ticket file "(?P<ticket_id>[^"]+)" should have a line with only a (?P<blank>tab|space) after "(?P<line>[^"]+)"')
def step_has_blank_line(context, ticket_id, blank, line):
    content = ticket_file(context, ticket_id).read_bytes()
    assert line.encode() + b'\n' + BLANKS[blank] + b'\n' in content, f'not in {content!r}'


@then(r'ticket file "(?P<ticket_id>[^"]+)" with the byte 0xE9 for each "(?P<char>.)" should be exactly')
def step_exactly_invalid_utf8(context, ticket_id, char):
    actual = ticket_file(context, ticket_id).read_bytes()
    expected = (context.text + '\n').encode().replace(char.encode(), b'\xe9')
    assert actual == expected, f'expected {expected!r}\nactual   {actual!r}'


@given(r'ticket file "(?P<ticket_id>[^"]+)" is a symlink')
def step_symlink(context, ticket_id):
    path = ticket_file(context, ticket_id)
    target = Path(context.test_dir) / f'{ticket_id}.target.md'
    path.rename(target)
    path.symlink_to(target)


@then(r'ticket file "(?P<ticket_id>[^"]+)" should be a symlink')
def step_still_symlink(context, ticket_id):
    assert ticket_file(context, ticket_id).is_symlink(), 'symlink was replaced'


@then(r'ticket file "(?P<ticket_id>[^"]+)" should be exactly')
def step_should_be_exactly(context, ticket_id):
    actual = ticket_file(context, ticket_id).read_bytes()
    expected = (context.text + '\n').encode()
    assert actual == expected, f'expected {expected!r}\nactual   {actual!r}'


@then(r'ticket file "(?P<ticket_id>[^"]+)" should be unchanged')
def step_unchanged(context, ticket_id):
    actual = ticket_file(context, ticket_id).read_bytes()
    expected = context.original_bytes[ticket_id]
    assert actual == expected, f'expected {expected!r}\nactual   {actual!r}'


@then(r'the tickets directory should hold only ticket files')
def step_no_temp_files(context):
    names = os.listdir(Path(context.test_dir) / '.tickets')
    extra = [n for n in names if not n.endswith('.md')]
    assert not extra, f'left-over files: {extra}'


@then(r'stdout should be empty')
def step_stdout_empty(context):
    assert context.stdout == '', f'stdout: {context.stdout!r}'


@then(r'stderr should contain "(?P<text>[^"]+)"')
def step_stderr_contains(context, text):
    assert text in context.stderr, f'missing {text!r} in stderr: {context.stderr!r}'


@then(r'stderr should end with "(?P<text>[^"]+)"')
def step_stderr_ends(context, text):
    assert context.stderr.rstrip('\n').endswith(text), f'{text!r} is not the end of stderr: {context.stderr!r}'


@then(r'stderr should not contain "(?P<text>[^"]+)"')
def step_stderr_not_contains(context, text):
    assert text not in context.stderr, f'unexpected {text!r} in stderr: {context.stderr!r}'


@then(r'stderr should mention "(?P<text>[^"]+)" (?P<count>\d+) times?')
def step_stderr_count(context, text, count):
    assert context.stderr.count(text) == int(count), f'stderr: {context.stderr!r}'


# ----------------------------------------------------------------------------
# Injected failures: a replacement for mv or awk, first in PATH for the one
# process under test. It works for every user, including root.
# ----------------------------------------------------------------------------

def replace_program(context, name, body):
    real = shutil.which(name)
    context.stub_log = Path(context.test_dir) / f'{name}.log'
    create_plugin(context, name, f'''#!/usr/bin/env bash
real={shlex.quote(real)}
log={shlex.quote(str(context.stub_log))}
last="${{!#}}"
{body}
''')


@given(r'mv renames and then changes "(?P<old>[^"]+)" to "(?P<new>[^"]+)"')
def step_mv_corrupts(context, old, new):
    replace_program(context, 'mv', f'''"$real" "$@" || exit
content=$(cat "$last"; printf x)
content=${{content%x}}
old={shlex.quote(old)} new={shlex.quote(new)}
printf '%s' "${{content/$old/$new}}" > "$last"
echo changed >> "$log"''')


@given(r'mv renames and then removes the target')
def step_mv_removes(context):
    replace_program(context, 'mv', '"$real" "$@" || exit\nrm -f "$last"\necho removed >> "$log"')


@given(r'mv renames and then empties the target')
def step_mv_empties(context):
    replace_program(context, 'mv', '"$real" "$@" || exit\n: > "$last"\necho emptied >> "$log"')


@given(r'mv fails on call (?P<number>\d+)')
def step_mv_fails(context, number):
    replace_program(context, 'mv', f'''echo call >> "$log"
[ "$(grep -c . "$log")" -eq {number} ] && exit 7
exec "$real" "$@"''')


@given(r'sed always fails')
def step_sed_fails(context):
    replace_program(context, 'sed', 'exit 9')


@given(r'a UTF-8 locale is active')
def step_utf8_locale(context):
    """Fail if there is none: the scenario would pass without testing anything."""
    names = subprocess.run(['locale', '-a'], capture_output=True, text=True, check=True).stdout.split()
    utf8 = [n for n in names if n.lower().endswith(('.utf-8', '.utf8'))]
    assert utf8, 'this machine has no UTF-8 locale'
    context.locale = utf8[0]


@given(r'jq is not installed')
def step_no_jq(context):
    """PATH holds only what the tool needs, without jq."""
    bin_dir = Path(context.test_dir) / 'bin'
    bin_dir.mkdir()
    for name in ('bash', 'env', 'awk', 'sed', 'grep', 'mv', 'rm', 'cat', 'ls', 'basename', 'dirname'):
        (bin_dir / name).symlink_to(shutil.which(name))
    context.only_path = str(bin_dir)


@given(r'awk always fails')
def step_awk_fails(context):
    replace_program(context, 'awk', 'echo call >> "$log"\nexit 9')


@given(r'awk fails when it reads a field')
def step_awk_fails_reading(context):
    replace_program(context, 'awk', '''case "$*" in
    *"fm-pass: read"*) echo call >> "$log"; exit 9 ;;
esac
exec "$real" "$@"''')


@given(r'awk fails when it builds the new content')
def step_awk_fails_writing(context):
    replace_program(context, 'awk', '''case "$*" in
    *"fm-pass: write"*) echo call >> "$log"; exit 9 ;;
esac
exec "$real" "$@"''')


@given(r'awk fails on call (?P<number>\d+) of building new content')
def step_awk_fails_writing_later(context, number):
    replace_program(context, 'awk', f'''case "$*" in
    *"fm-pass: write"*)
        echo call >> "$log"
        [ "$(grep -c . "$log")" -eq {number} ] && exit 9 ;;
esac
exec "$real" "$@"''')


@given(r'ticket file "(?P<ticket_id>[^"]+)" disappears after its check')
def step_vanishes_after_check(context, ticket_id):
    replace_program(context, 'awk', f'''"$real" "$@"; rc=$?
case "$*" in
    *"fm-pass: check"*"/{ticket_id}.md")
        if [ "$rc" -eq 0 ]; then rm -f "$last"; echo vanished >> "$log"; fi ;;
esac
exit "$rc"''')


@then(r'the injected failure should have happened')
def step_injection_reached(context):
    assert context.stub_log.exists(), 'the replacement program was never triggered'


@given(r'(?P<count>\d+) closed tickets exist')
def step_many_closed_tickets(context, count):
    for number in range(int(count)):
        write_ticket(context, f'many-{number:05d}',
                     f'---\nid: many-{number:05d}\nstatus: closed\n---\n# Ticket {number}\n'.encode())
