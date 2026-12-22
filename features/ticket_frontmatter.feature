Feature: Frontmatter-scoped writes
  As a user with field-like lines in a ticket body
  I want commands to write only the frontmatter and update to read back
  So that a success message can be trusted

  Background:
    Given a clean tickets directory

  Scenario: update inserts a missing field although the body has a matching line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      reason: quoted in the text
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should succeed
    And the output should be "Updated 1 field(s) on t-1"
    And ticket file "t-1" should be exactly
      """
      ---
      reason: new
      id: t-1
      status: open
      ---
      # Title

      reason: quoted in the text
      """
    And the tickets directory should hold only ticket files

  Scenario: update replaces an existing field in place
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      status: open
      ---
      # Title

      reason: quoted in the text
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: new
      status: open
      ---
      # Title

      reason: quoted in the text
      """

  Scenario: update with the stored value succeeds and keeps the bytes
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      status: open
      ---
      # Title

      reason: quoted in the text
      """
    When I run "ticket update t-1 --reason=old"
    Then the command should succeed
    And the output should be "Updated 1 field(s) on t-1"
    And ticket file "t-1" should be unchanged

  Scenario: update ignores a field line after a rule in the body
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title
      ---
      reason: body
      ---
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: new
      ---
      # Title
      ---
      reason: body
      ---
      """

  Scenario: update stores special characters byte-exact
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 '--reason=a & b \\n | c: (d) #x'"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: a & b \\n | c: (d) #x
      ---
      # Title

      Text
      """

  Scenario: an empty value removes the field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      status: open
      ---
      # Title

      reason: quoted in the text
      """
    When I run "ticket update t-1 --reason="
    Then the command should succeed
    And the output should be "Updated 1 field(s) on t-1"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      reason: quoted in the text
      """

  Scenario: an empty value for a missing field changes nothing
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      reason: quoted in the text
      """
    When I run "ticket update t-1 --reason="
    Then the command should succeed
    And the output should be "Updated 1 field(s) on t-1"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: new fields keep the order of single updates
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --xa=1 --xb=2"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      xb: 2
      xa: 1
      id: t-1
      status: open
      ---
      # Title

      Text
      """

  Scenario: a field named twice ends with the last value
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=one --reason=two"
    Then the command should succeed
    And the output should be "Updated 2 field(s) on t-1"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: two
      ---
      # Title

      Text
      """

  Scenario: removing and setting a field again equals two single updates
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason= --reason=two"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      reason: two
      id: t-1
      status: open
      ---
      # Title

      Text
      """

  Scenario: a field name is not a pattern or a prefix
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason_code: 7
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      reason: new
      id: t-1
      reason_code: 7
      status: open
      ---
      # Title

      Text
      """

  Scenario: update writes nothing when an immutable field follows a valid field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new --id=x"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "field 'id' is immutable"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update writes nothing when an invalid value follows a valid field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new --priority=9"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "priority must be 0-4"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update writes nothing when invalid JSON follows a valid field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new '--list=[nope]'"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "invalid JSON for list"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update writes nothing when an unknown argument follows
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new stray"
    Then the command should exit with code 1
    And stderr should contain "unknown argument 'stray'"
    And stderr should contain "Usage:"
    And ticket file "t-1" should be unchanged

  Scenario: update refuses a duplicate field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: a
      reason: b
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --other=1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses a space before the colon
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason : a
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --other=1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "space before the colon"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses an indented block value
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: |
        a
        b
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --other=1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses an unindented list value
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason:
      - a
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --other=1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses a list after a blank line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason:

      # note
        - a
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --other=1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses a multi-line value as last field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      reason: a
        b
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --other=1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses to remove a multi-line field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: |
        a
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason="
    Then the command should exit with code 1
    And stderr should contain "multi-line"
    And ticket file "t-1" should be unchanged

  Scenario: blank and comment lines do not make a field multi-line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: a

      # note
      Next-Key : 1
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=b"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: b

      # note
      Next-Key : 1
      ---
      # Title

      Text
      """

  Scenario: update refuses a file with no frontmatter
    Given ticket file "t-1" with exact content
      """
      # Title
      reason: a
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "no valid frontmatter"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses a file with no closing line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: a
      # Title
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "no valid frontmatter"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses a file with an empty frontmatter
    Given ticket file "t-1" with exact content
      """
      ---
      ---
      reason: a
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "no valid frontmatter"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses a file with only blank lines in the frontmatter
    Given ticket file "t-1" with exact content
      """
      ---

      ---
      reason: a
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "no valid frontmatter"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update refuses a value with a leading space
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 '--reason= new'"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "reason"
    And stderr should contain "leading space"
    And ticket file "t-1" should be unchanged

  Scenario: update refuses a value with a line break
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 \"--reason=$(printf 'a\nb')\""
    Then the command should exit with code 1
    And stderr should contain "reason"
    And stderr should contain "line break"
    And ticket file "t-1" should be unchanged

  Scenario: update refuses a value with a carriage return
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 \"--reason=$(printf 'a\rb')\""
    Then the command should exit with code 1
    And stderr should contain "reason"
    And stderr should contain "line break"
    And ticket file "t-1" should be unchanged

  Scenario: update refuses a symlink
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    And ticket file "t-1" is a symlink
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "symlink"
    And ticket file "t-1" should be a symlink
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update converts a CRLF file and says so once
    Given ticket file "t-1" with CRLF content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new --other=1"
    Then the command should succeed
    And stderr should mention "CRLF" 1 time
    And ticket file "t-1" should be exactly
      """
      ---
      other: 1
      id: t-1
      reason: new
      ---
      # Title

      Text
      """

  Scenario: update converts a CRLF file when the value stays the same
    Given ticket file "t-1" with CRLF content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=old"
    Then the command should succeed
    And stderr should contain "CRLF"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """

  Scenario: removing a missing field leaves a CRLF file alone
    Given ticket file "t-1" with CRLF content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason="
    Then the command should succeed
    And stderr should not contain "CRLF"
    And ticket file "t-1" should be unchanged

  Scenario: update adds the missing final newline
    Given ticket file "t-1" with content lacking a final newline
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: new
      ---
      # Title

      Text
      """

  Scenario: update reports a value that reads back differently
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      other: x
      ---
      # Title

      Text
      """
    And mv renames and then changes "reason: new" to "reason: bad"
    When I run "ticket update t-1 --other=y --reason=new"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "reason"
    And stderr should contain "expected 'new'"
    And stderr should contain "read 'bad'"
    And stderr should contain "file was changed"
    And stderr should contain "confirmed: other"
    And stdout should be empty
    And the tickets directory should hold only ticket files

  Scenario: update reports a removed field that is still there
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      other: x
      ---
      # Title

      Text
      """
    And mv renames and then changes "other: x" to "reason: back"
    When I run "ticket update t-1 --reason="
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "expected no field"
    And stderr should contain "read 'back'"

  Scenario: update reports a read-back that cannot read
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    And mv renames and then removes the target
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "could not be read back"
    And stderr should contain "file was changed"
    And stdout should be empty

  Scenario: update reports a failed rename
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    And mv fails on call 1
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "t-1"
    And stderr should contain "cannot replace"
    And stderr should contain "no field was set"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update reports a failed build of the new content
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    And awk fails when it builds the new content
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot write"
    And stderr should contain "no field was set"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update reports a failed read
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    And awk always fails
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot read"
    And stderr should contain "no field was set"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: status inserts a missing field although the body has a matching line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      type: task
      ---
      # T
      status: quoted
      """
    When I run "ticket status t-1 closed"
    Then the command should succeed
    And the output should be "Updated t-1 -> closed"
    And ticket file "t-1" should be exactly
      """
      ---
      status: closed
      id: t-1
      type: task
      ---
      # T
      status: quoted
      """
    And the tickets directory should hold only ticket files

  Scenario: dep inserts a missing deps line although the body has one
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # T
      deps: [x]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should succeed
    And the output should be "Added dependency: t-1 -> t-2"
    And ticket file "t-1" should be exactly
      """
      ---
      deps: [t-2]
      id: t-1
      status: open
      ---
      # T
      deps: [x]
      """
    And the tickets directory should hold only ticket files

  Scenario: dep fills an empty deps line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps:
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      deps: [t-2]
      status: open
      ---
      # Title

      Text
      """

  Scenario: dep keeps the entries of a CRLF file
    Given ticket file "t-1" with CRLF content
      """
      ---
      id: t-1
      deps: [t-9]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should succeed
    And stderr should contain "CRLF"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      deps: [t-9, t-2]
      ---
      # Title

      Text
      """

  Scenario: dep ignores a deps line after a rule in the body
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: []
      ---
      # T
      ---
      deps: [t-2]
      links: [t-2]
      ---
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      deps: [t-2]
      ---
      # T
      ---
      deps: [t-2]
      links: [t-2]
      ---
      """

  Scenario: undep ignores a deps line after a rule in the body
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: [t-2, t-3]
      ---
      # T
      ---
      deps: [t-2]
      links: [t-2]
      ---
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      deps: [t-3]
      ---
      # T
      ---
      deps: [t-2]
      links: [t-2]
      ---
      """

  Scenario: undep treats a missing deps line as an empty list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And the output should be "Dependency not found"
    And ticket file "t-1" should be unchanged

  Scenario: undep treats a empty deps line as an empty list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps:
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And the output should be "Dependency not found"
    And ticket file "t-1" should be unchanged

  Scenario: unlink ignores a links line after a rule in the body
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # T
      ---
      deps: [t-2]
      links: [t-2]
      ---
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should succeed
    And the output should be "Removed link: t-1 <-> t-2"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      links: []
      ---
      # T
      ---
      deps: [t-2]
      links: [t-2]
      ---
      """
    And ticket file "t-2" should be exactly
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    And the tickets directory should hold only ticket files

  Scenario: unlink treats a missing links line as an empty list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And the output should be "Link not found"
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged

  Scenario: link writes only the frontmatter line and counts it once
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # T
      links: [quoted]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should succeed
    And the output should be "Added 2 link(s) between 2 tickets"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # T
      links: [quoted]
      """
    And ticket file "t-2" should be exactly
      """
      ---
      id: t-2
      status: open
      deps: []
      links: [t-1]
      ---
      # B
      """
    And the tickets directory should hold only ticket files

  Scenario: link inserts the line where only one ticket lacks it
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should succeed
    And the output should be "Added 2 link(s) between 2 tickets"
    And ticket file "t-1" should be exactly
      """
      ---
      links: [t-2]
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" should be exactly
      """
      ---
      id: t-2
      status: open
      deps: []
      links: [t-1]
      ---
      # B
      """

  Scenario: link inserts the line where both tickets lack it
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should succeed
    And the output should be "Added 2 link(s) between 2 tickets"
    And ticket file "t-1" should be exactly
      """
      ---
      links: [t-2]
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" should be exactly
      """
      ---
      links: [t-1]
      id: t-2
      status: open
      ---
      # B
      """

  Scenario: link adds several tickets in argument order
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-9]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    And ticket file "t-3" with exact content
      """
      ---
      id: t-3
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-3 t-2"
    Then the command should succeed
    And the output should be "Added 6 link(s) between 3 tickets"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      links: [t-9, t-3, t-2]
      ---
      # Title

      Text
      """

  Scenario: link leaves a complete CRLF ticket alone
    Given ticket file "t-1" with CRLF content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should succeed
    And the output should be "Added 1 link(s) between 2 tickets"
    And ticket file "t-1" should be unchanged
    And stderr should not contain "CRLF"

  Scenario: link of a ticket with itself
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    When I run "ticket link t-1 t-1"
    Then the command should succeed
    And the output should be "Added 1 link(s) between 2 tickets"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      links: [t-1]
      ---
      # Title

      Text
      """
    And the tickets directory should hold only ticket files

  Scenario: link of a ticket with its own partial ID
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    When I run "ticket link t-1 -1"
    Then the command should succeed
    And the output should be "Added 1 link(s) between 2 tickets"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      links: [t-1]
      ---
      # Title

      Text
      """
    And the tickets directory should hold only ticket files

  Scenario: status refuses a duplicate line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: []
      status: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket status t-1 closed"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "status"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: status refuses a space before the colon
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status : []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket status t-1 closed"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "status"
    And stderr should contain "space before the colon"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: status refuses a block list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status:
        - t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket status t-1 closed"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "status"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: status refuses a file without frontmatter
    Given ticket file "t-1" with exact content
      """
      # T
      status: [t-2]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket status t-1 closed"
    Then the command should exit with code 1
    And stderr should contain "no valid frontmatter"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: status refuses a symlink
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    And ticket file "t-1" is a symlink
    When I run "ticket status t-1 closed"
    Then the command should exit with code 1
    And stderr should contain "symlink"
    And ticket file "t-1" should be a symlink
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep refuses a duplicate line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: []
      deps: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep refuses a space before the colon
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps : []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "space before the colon"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep refuses a block list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps:
        - t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep refuses a value that is no list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "not a list"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep refuses a file without frontmatter
    Given ticket file "t-1" with exact content
      """
      # T
      deps: [t-2]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "no valid frontmatter"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep refuses a symlink
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    And ticket file "t-1" is a symlink
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "symlink"
    And ticket file "t-1" should be a symlink
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep refuses a duplicate line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: []
      deps: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep refuses a space before the colon
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps : []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "space before the colon"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep refuses a block list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps:
        - t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep refuses a value that is no list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "deps"
    And stderr should contain "not a list"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep refuses a file without frontmatter
    Given ticket file "t-1" with exact content
      """
      # T
      deps: [t-2]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "no valid frontmatter"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep refuses a symlink
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    And ticket file "t-1" is a symlink
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "symlink"
    And ticket file "t-1" should be a symlink
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link refuses a duplicate line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link refuses a space before the colon
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links : []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "space before the colon"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link refuses a block list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links:
        - t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link refuses a value that is no list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "not a list"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link refuses a file without frontmatter
    Given ticket file "t-1" with exact content
      """
      # T
      links: [t-2]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "no valid frontmatter"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link refuses a symlink
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    And ticket file "t-1" is a symlink
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "symlink"
    And ticket file "t-1" should be a symlink
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink refuses a duplicate line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink refuses a space before the colon
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links : []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "space before the colon"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink refuses a block list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links:
        - t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink refuses a value that is no list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: t-2
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "links"
    And stderr should contain "not a list"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink refuses a file without frontmatter
    Given ticket file "t-1" with exact content
      """
      # T
      links: [t-2]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "no valid frontmatter"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink refuses a symlink
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    And ticket file "t-1" is a symlink
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "symlink"
    And ticket file "t-1" should be a symlink
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep checks the file before it reports an existing dependency
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: [t-2]
      deps: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      ---
      # B
      """
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "duplicate"
    And the output should not contain "already exists"
    And ticket file "t-1" should be unchanged

  Scenario: link writes nothing when only the second ticket is refused
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      links: []
      ---
      # B
      """
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-2"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink writes nothing when only the second ticket is refused
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "t-2"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep reports a read error on t-1 after the check
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      deps: []
      ---
      # B
      """
    And ticket file "t-1" disappears after its check
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "t-1"
    And stderr should contain "cannot read"
    And stderr should not contain "cannot write"
    And stdout should be empty
    And the output should not contain "not found"
    And the output should not contain "already exist"
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep reports a read error on t-1 after the check
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      deps: []
      ---
      # B
      """
    And ticket file "t-1" disappears after its check
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "t-1"
    And stderr should contain "cannot read"
    And stderr should not contain "cannot write"
    And stdout should be empty
    And the output should not contain "not found"
    And the output should not contain "already exist"
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link reports a read error on t-1 after the check
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    And ticket file "t-1" disappears after its check
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "t-1"
    And stderr should contain "cannot read"
    And stderr should not contain "cannot write"
    And stdout should be empty
    And the output should not contain "not found"
    And the output should not contain "already exist"
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink reports a read error on t-1 after the check
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      ---
      # B
      """
    And ticket file "t-1" disappears after its check
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "t-1"
    And stderr should contain "cannot read"
    And stderr should not contain "cannot write"
    And stdout should be empty
    And the output should not contain "not found"
    And the output should not contain "already exist"
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink reports a read error on t-2 after the check
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      ---
      # B
      """
    And ticket file "t-2" disappears after its check
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "t-2"
    And stderr should contain "cannot read"
    And stderr should not contain "cannot write"
    And stdout should be empty
    And the output should not contain "not found"
    And the output should not contain "already exist"
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link names both sides when the second rename fails
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    And mv fails on call 2
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "changed: t-1"
    And stderr should contain "not changed: t-2"
    And stdout should be empty
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink names both sides when the second rename fails
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      ---
      # B
      """
    And mv fails on call 2
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "changed: t-1"
    And stderr should contain "not changed: t-2"
    And stdout should be empty
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: status ends with 1 when the rename fails
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    And mv fails on call 1
    When I run "ticket status t-1 closed"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot replace"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: dep ends with 1 when the rename fails
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    And mv fails on call 1
    When I run "ticket dep t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot replace"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: undep ends with 1 when the rename fails
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    And mv fails on call 1
    When I run "ticket undep t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot replace"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: link ends with 1 when the rename fails
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # B
      """
    And mv fails on call 1
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot replace"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink ends with 1 when the rename fails
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      ---
      # B
      """
    And mv fails on call 1
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot replace"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update works on a file git does not know
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: new
      ---
      # Title

      Text
      """

  Scenario: link renames nothing when the second file cannot be built
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: []
      ---
      # t-1
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: []
      ---
      # t-2
      """
    And awk fails on call 2 of building new content
    When I run "ticket link t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot write"
    And stderr should contain "t-2"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink renames nothing when the second file cannot be built
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # t-1
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: [t-1]
      ---
      # t-2
      """
    And awk fails on call 2 of building new content
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot write"
    And stderr should contain "t-2"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files
