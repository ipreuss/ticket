Feature: Frontmatter-scoped update
  As a user with field-like lines in a ticket body
  I want update to write only the frontmatter and to read back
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
    And stderr should end with "; the file was changed; confirmed: other"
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
    And stderr should end with "; the file was changed; confirmed: none"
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

  Scenario Outline: update refuses a value with more than one JSON document
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      priority: 2
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 '--tags=<value>' <more>"
    Then the command should exit with code 1
    And stderr should contain "invalid JSON for tags"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | value    | more         |
      | [1] [2]  |              |
      | [1] [2]  | --priority=3 |
      | [1][2]   | --priority=3 |
      | [1] 2 [] |              |

  Scenario: update refuses a JSON array when jq is missing
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      priority: 2
      ---
      # Title

      Text
      """
    And jq is not installed
    When I run "ticket update t-1 --priority=3 '--tags=[1]'"
    Then the command should exit with code 1
    And stderr should contain "jq is required"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: update stores letters outside ASCII byte-exact
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 '--reason=fällig – für „Größe“ 🌱'"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      reason: fällig – für „Größe“ 🌱
      ---
      # Title

      Text
      """

  Scenario Outline: update refuses a value whose next line only looks like a comment
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: <start>
        # actual text
      ---
      # Title

      Text
      """
    When I run "ticket update t-1 --reason=new"
    Then the command should exit with code 1
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | start      |
      | \|         |
      | \|-        |
      | \|+        |
      | \|2        |
      | \| # note  |
      | >          |
      | >2+ # note |
      | &anchor \| |
      | "open      |
      | 'open      |
      | "don't     |
      | 'say "hi   |
      | "say \"hi  |
      | 'it''s     |

  Scenario Outline: an indented comment below a complete value does not make it multi-line
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: <value>
        # note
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
      ---
      # Title

      Text
      """

    Examples:
      | value   |
      | a       |
      | "a"     |
      | 'a'     |
      | 'it''s' |
      | "don't" |
      | ""      |

  Scenario: update of a plain field above a list field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: a
      tags:
        - x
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
      tags:
        - x
      ---
      # Title

      Text
      """

  Scenario Outline: update does not take a failed read-back for a removed field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      reason: old
      ---
      # Title

      Text
      """
    And mv renames and then <damages> the target
    When I run "ticket update t-1 --reason="
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should end with "could not be read back; the file was changed; confirmed: none"
    And stdout should be empty

    Examples:
      | damages |
      | removes |
      | empties |

  Scenario: update says when a failed read-back follows an unchanged file
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      ---
      # Title

      Text
      """
    And awk fails when it reads a field
    When I run "ticket update t-1 --reason="
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should end with "could not be read back; the file was not changed; confirmed: none"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
