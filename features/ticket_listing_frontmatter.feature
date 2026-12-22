Feature: Listings read only the frontmatter
  As a user with a rule and field-like lines in a ticket body
  I want listings to stop at the end of the frontmatter
  So that body text never changes what they show

  Background:
    Given a clean tickets directory

  Scenario: ready lists a ticket that is closed only in its body
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      ---
      status: closed
      """
    When I run "ticket ready"
    Then the command should succeed
    And the output should contain "t-1"

  Scenario: blocked ignores a dependency named only in the body
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      ---
      deps: [t-2]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-2 title

      x
      """
    When I run "ticket blocked"
    Then the command should succeed
    And the output should not contain "t-1"

  Scenario: closed ignores a ticket that is closed only in its body
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      ---
      status: closed
      """
    When I run "ticket closed"
    Then the command should succeed
    And the output should not contain "t-1"

  Scenario: ls shows the status from the frontmatter
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      ---
      status: closed
      """
    When I run "ticket ls --status=open"
    Then the command should succeed
    And the output should contain "t-1"

  Scenario: query emits only frontmatter fields
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      ---
      extra: body
      """
    When I run "ticket query"
    Then the command should succeed
    And the output should contain "t-1"
    And the output should not contain "extra"

  Scenario: dep tree ignores a dependency named only in the body
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      ---
      deps: [t-2]
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-2 title

      x
      """
    When I run "ticket dep tree t-1"
    Then the command should succeed
    And the output should contain "t-1"
    And the output should not contain "t-2"

  Scenario: dep cycle ignores a cycle that exists only in a body
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: [t-2]
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      x
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-2 title

      ---
      deps: [t-1]
      """
    When I run "ticket dep cycle"
    Then the command should succeed
    And the output should contain "No dependency cycles found"

  Scenario: show ignores a relation named only in another body
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      x
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-2 title

      ---
      parent: t-1
      """
    When I run "ticket show t-1"
    Then the command should succeed
    And the output should not contain "## Children"

  Scenario: show does not annotate a parent line in the body
    And ticket file "t-1" with exact content
      """
      ---
      id: t-1
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-1 title

      ---
      parent: t-2
      """
    And ticket file "t-2" with exact content
      """
      ---
      id: t-2
      status: open
      deps: []
      links: []
      type: task
      priority: 2
      ---
      # t-2 title

      x
      """
    When I run "ticket show t-1"
    Then the command should succeed
    And the output should contain "parent: t-2"
    And the output should not contain "parent: t-2  #"

  Scenario: closed works when the file list is longer than a pipe buffer
    Given 2500 closed tickets exist
    When I run "ticket closed --limit=3"
    Then the command should succeed
    And the output line count should be 3
