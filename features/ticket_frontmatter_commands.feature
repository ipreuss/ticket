Feature: Frontmatter-scoped status, dep, undep, link and unlink
  As a user with field-like lines in a ticket body
  I want these commands to read and write only the frontmatter
  So that a body line can neither hide nor swallow a value

  Background:
    Given a clean tickets directory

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

  Scenario Outline: a duplicate line is refused
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: []
      <field>: []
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
    When I run "ticket <command>"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "<field>"
    And stderr should contain "duplicate"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command           | field  |
      | status t-1 closed | status |
      | dep t-1 t-2       | deps   |
      | undep t-1 t-2     | deps   |
      | link t-1 t-2      | links  |
      | unlink t-1 t-2    | links  |

  Scenario Outline: a space before the colon is refused
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field> : []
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
    When I run "ticket <command>"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "<field>"
    And stderr should contain "space before the colon"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command           | field  |
      | status t-1 closed | status |
      | dep t-1 t-2       | deps   |
      | undep t-1 t-2     | deps   |
      | link t-1 t-2      | links  |
      | unlink t-1 t-2    | links  |

  Scenario Outline: a block list is refused
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>:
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
    When I run "ticket <command>"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "<field>"
    And stderr should contain "multi-line"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command           | field  |
      | status t-1 closed | status |
      | dep t-1 t-2       | deps   |
      | undep t-1 t-2     | deps   |
      | link t-1 t-2      | links  |
      | unlink t-1 t-2    | links  |

  Scenario Outline: a value that is no list is refused
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: t-2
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
    When I run "ticket <command>"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "<field>"
    And stderr should contain "not a list"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command        | field |
      | dep t-1 t-2    | deps  |
      | undep t-1 t-2  | deps  |
      | link t-1 t-2   | links |
      | unlink t-1 t-2 | links |

  Scenario Outline: a file without frontmatter is refused
    Given ticket file "t-1" with exact content
      """
      # T
      <field>: [t-2]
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
    When I run "ticket <command>"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "<field>"
    And stderr should contain "no valid frontmatter"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command           | field  |
      | status t-1 closed | status |
      | dep t-1 t-2       | deps   |
      | undep t-1 t-2     | deps   |
      | link t-1 t-2      | links  |
      | unlink t-1 t-2    | links  |

  Scenario Outline: a symlink is refused
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: []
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
    When I run "ticket <command>"
    Then the command should exit with code 1
    And stderr should contain "t-1"
    And stderr should contain "<field>"
    And stderr should contain "symlink"
    And stdout should be empty
    And ticket file "t-1" should be a symlink
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command           | field  |
      | status t-1 closed | status |
      | dep t-1 t-2       | deps   |
      | undep t-1 t-2     | deps   |
      | link t-1 t-2      | links  |
      | unlink t-1 t-2    | links  |

  Scenario Outline: a read error after the check is reported
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: <own>
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      <field>: <other>
      ---
      # B
      """
    And ticket file "<gone>" disappears after its check
    When I run "ticket <command>"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "<gone>"
    And stderr should contain "cannot read"
    And stderr should not contain "cannot write"
    And stdout should be empty
    And the output should not contain "not found"
    And the output should not contain "already exist"
    And ticket file "<kept>" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command        | field | own   | other | gone | kept |
      | dep t-1 t-2    | deps  | []    | []    | t-1  | t-2  |
      | undep t-1 t-2  | deps  | [t-2] | []    | t-1  | t-2  |
      | link t-1 t-2   | links | []    | []    | t-1  | t-2  |
      | unlink t-1 t-2 | links | [t-2] | [t-1] | t-1  | t-2  |
      | unlink t-1 t-2 | links | [t-2] | [t-1] | t-2  | t-1  |

  Scenario Outline: a failed rename ends with 1
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: <own>
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      <field>: <other>
      ---
      # B
      """
    And mv fails on call 1
    When I run "ticket <command>"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot replace the file of t-1 (changed: none; not changed: t-1"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command           | field  | own   | other |
      | status t-1 closed | status | open  | open  |
      | dep t-1 t-2       | deps   | []    | []    |
      | undep t-1 t-2     | deps   | [t-2] | []    |
      | link t-1 t-2      | links  | []    | []    |
      | unlink t-1 t-2    | links  | [t-2] | [t-1] |

  Scenario Outline: a failed second rename names both sides
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: <own>
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: <other>
      ---
      # B
      """
    And mv fails on call 2
    When I run "ticket <command>"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "(changed: t-1; not changed: t-2)"
    And stdout should be empty
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command        | own   | other |
      | link t-1 t-2   | []    | []    |
      | unlink t-1 t-2 | [t-2] | [t-1] |

  Scenario Outline: nothing is renamed when the second file cannot be built
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: <own>
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: <other>
      ---
      # B
      """
    And awk fails on call 2 of building new content
    When I run "ticket <command>"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "cannot write"
    And stderr should contain "t-2"
    And stdout should be empty
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command        | own   | other |
      | link t-1 t-2   | []    | []    |
      | unlink t-1 t-2 | [t-2] | [t-1] |

  Scenario: a failed second of three renames names every ticket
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
    And ticket file "t-3" with exact content
      """
      ---
      id: t-3
      links: []
      ---
      # t-3
      """
    And mv fails on call 2
    When I run "ticket link t-1 t-2 t-3"
    Then the command should exit with code 1
    And the injected failure should have happened
    And stderr should contain "(changed: t-1; not changed: t-2, t-3)"
    And stdout should be empty
    And ticket file "t-2" should be unchanged
    And ticket file "t-3" should be unchanged
    And the tickets directory should hold only ticket files

  Scenario: unlink checks the second ticket before it looks for the link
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
      links: []
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should exit with code 1
    And stderr should contain "duplicate"
    And the output should not contain "not found"
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged

  Scenario Outline: a matching body line does not stand in for a missing field
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      ---
      # Title

      <field>: [t-2]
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
    When I run "ticket <command>"
    Then the command should exit with code 1
    And the output should be "<message>"
    And ticket file "t-1" should be unchanged
    And ticket file "t-2" should be unchanged
    And the tickets directory should hold only ticket files

    Examples:
      | command        | field | message              |
      | undep t-1 t-2  | deps  | Dependency not found |
      | unlink t-1 t-2 | links | Link not found       |

  Scenario: link inserts a missing line although the body has a matching one
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      ---
      # Title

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
    Then the command should succeed
    And the output should be "Added 2 link(s) between 2 tickets"
    And ticket file "t-1" should be exactly
      """
      ---
      links: [t-2]
      id: t-1
      ---
      # Title

      links: [t-2]
      """
    And the tickets directory should hold only ticket files

  Scenario Outline: an ID inside another ID is not the same entry
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: <before>
      ---
      # Title

      Text
      """
    And ticket file "t-abc" with exact content
      """
      ---
      id: t-abc
      links: []
      ---
      # B
      """
    And ticket file "t-abcd" with exact content
      """
      ---
      id: t-abcd
      links: [t-1]
      ---
      # C
      """
    When I run "ticket <command>"
    Then the command should exit with code <code>
    And the output should contain "<message>"
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      <field>: <after>
      ---
      # Title

      Text
      """
    And ticket file "t-abcd" should be unchanged

    Examples:
      | command          | field | before          | code | message              | after           |
      | dep t-1 t-abc    | deps  | [t-abcd]        | 0    | Added dependency     | [t-abcd, t-abc] |
      | undep t-1 t-abc  | deps  | [t-abcd]        | 1    | Dependency not found | [t-abcd]        |
      | undep t-1 t-abc  | deps  | [t-abcd, t-abc] | 0    | Removed dependency   | [t-abcd]        |
      | link t-1 t-abc   | links | [t-abcd]        | 0    | Added 2 link(s)      | [t-abcd, t-abc] |
      | unlink t-1 t-abc | links | [t-abcd]        | 1    | Link not found       | [t-abcd]        |
      | unlink t-1 t-abc | links | [t-abcd, t-abc] | 0    | Removed link         | [t-abcd]        |
      | dep t-1 t-abc    | deps  | [xt-abc]        | 0    | Added dependency     | [xt-abc, t-abc] |
      | undep t-1 t-abc  | deps  | [xt-abc]        | 1    | Dependency not found | [xt-abc]        |
      | unlink t-1 t-abc | links | [xt-abc]        | 1    | Link not found       | [xt-abc]        |
      | link t-1 t-abc   | links | [xt-abc]        | 0    | Added 2 link(s)      | [xt-abc, t-abc] |

  Scenario Outline: every form of a bracket list is understood
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      deps: <before>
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
      ---
      # C
      """
    When I run "ticket <command>"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      deps: <after>
      ---
      # Title

      Text
      """

    Examples:
      | command       | before          | after      |
      | dep t-1 t-3   | [ ]             | [t-3]      |
      | dep t-1 t-3   | [t-2,]          | [t-2, t-3] |
      | dep t-1 t-3   | [ t-2 ]         | [t-2, t-3] |
      | dep t-1 t-3   | ["t-3"]         | ["t-3"]    |
      | dep t-1 t-3   | ['t-3']         | ['t-3']    |
      | undep t-1 t-2 | ["t-2", "t-3"]  | ["t-3"]    |
      | undep t-1 t-2 | ['t-2', 't-3']  | ['t-3']    |
      | undep t-1 t-2 | [t-2,t-3]       | [t-3]      |
      | undep t-1 t-2 | [t-3,  t-2]     | [t-3]      |
      | undep t-1 t-2 | [t-2, t-3, t-2] | [t-3]      |

  Scenario Outline: a tab before the list does not nest the brackets
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>:	[t-3]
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
    When I run "ticket <command>"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      <field>: [t-3, t-2]
      ---
      # Title

      Text
      """

    Examples:
      | command      | field |
      | dep t-1 t-2  | deps  |
      | link t-1 t-2 | links |

  Scenario Outline: editing a list does not depend on sed
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: <own>
      ---
      # Title

      Text
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: <other>
      ---
      # B
      """
    And sed always fails
    When I run "ticket <command>"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      <field>: <after>
      ---
      # Title

      Text
      """

    Examples:
      | command        | field | own        | other | after      |
      | dep t-1 t-2    | deps  | [t-3]      | []    | [t-3, t-2] |
      | undep t-1 t-2  | deps  | [t-2, t-3] | []    | [t-3]      |
      | link t-1 t-2   | links | [t-3]      | []    | [t-3, t-2] |
      | unlink t-1 t-2 | links | [t-2, t-3] | [t-1] | [t-3]      |

  Scenario Outline: a byte that is not UTF-8 does not empty the list
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      <field>: [t-@, t-2]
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
    And ticket file "t-1" has the byte 0xE9 for each "@"
    And a UTF-8 locale is active
    When I run "ticket <command>"
    Then the command should succeed
    And ticket file "t-1" with the byte 0xE9 for each "@" should be exactly
      """
      ---
      id: t-1
      <field>: [t-@]
      ---
      # Title

      Text
      """

    Examples:
      | command        | field |
      | undep t-1 t-2  | deps  |
      | unlink t-1 t-2 | links |

  Scenario Outline: quoted entries count for both sides of a link
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: <own>
      ---
      # A
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      links: <other>
      ---
      # B
      """
    When I run "ticket <command>"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      links: <own after>
      ---
      # A
      """
    And ticket file "t-2" should be exactly
      """
      ---
      id: t-2
      links: <other after>
      ---
      # B
      """

    Examples:
      | command        | own     | other        | own after | other after |
      | link t-1 t-2   | ["t-2"] | []           | ["t-2"]   | [t-1]       |
      | unlink t-1 t-2 | ["t-2"] | ['t-1', t-3] | []        | [t-3]       |
      | link t-1 t-2   | ['t-2'] | []           | ['t-2']   | [t-1]       |

  Scenario: unlink leaves the second ticket alone when it has no link back
    Given ticket file "t-1" with exact content
      """
      ---
      id: t-1
      links: [t-2]
      ---
      # A
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      ---
      # B
      """
    When I run "ticket unlink t-1 t-2"
    Then the command should succeed
    And ticket file "t-1" should be exactly
      """
      ---
      id: t-1
      links: []
      ---
      # A
      """
    And ticket file "t-2" should be unchanged
