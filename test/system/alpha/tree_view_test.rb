# frozen_string_literal: true

require "system/test_case"
require "test_helpers/tree_view_helpers"

module Alpha
  class IntegrationTreeViewTest < System::TestCase
    include Primer::DriverTestHelpers
    include Primer::KeyboardTestHelpers
    include Primer::JsTestHelpers

    include Primer::TreeViewHelpers

    ##### TEST HELPERS #####

    def active_element
      page.evaluate_script("document.activeElement")
    end

    def remove_fail_param_from_fragment_src_for(*path)
      evaluate_multiline_script(<<~JS)
        const selector = CSS.escape(JSON.stringify(#{path.inspect}))
        const includeFragment = document.querySelector(`[data-path="${selector}"]`).closest('li').querySelector('tree-view-include-fragment')
        const relativeUrl = includeFragment.getAttribute('src')
        const url = new URL(relativeUrl, 'http://dummy')
        url.searchParams.delete('fail')
        const newUrl = `${url.pathname}?${url.searchParams.toString()}`
        includeFragment.setAttribute('src', newUrl)
      JS
    end

    def capture_event(event_name, cancel: false)
      evaluate_multiline_script(<<~JS)
        window.treeViewEventDetails = null
        const treeViewShouldCancelEvent = #{cancel}

        document.querySelector('tree-view').addEventListener('#{event_name}', (event) => {
          window.treeViewEventDetails = event.detail

          if (treeViewShouldCancelEvent) {
            event.preventDefault()
          }
        })
      JS

      yield

      return page.evaluate_script("window.treeViewEventDetails")
    end

    def assert_window_opened(to: nil, &block)
      window = window_opened_by(&block)

      return unless to

      within_window(window) do
        assert_current_path to
      end
    end

    def refute_window_opened(&block)
      error_classes = chrome? ?
                        [Capybara::Cuprite::MouseEventFailed] :
                        [Selenium::WebDriver::Error::ElementClickInterceptedError]

      assert_raises(Capybara::WindowError, *error_classes) do
        window_opened_by(&block)
      end
    end

    def refute_alert(&block)
      error_classes = chrome? ?
                        [Capybara::Cuprite::MouseEventFailed] :
                        [Selenium::WebDriver::Error::ElementClickInterceptedError]

      assert_raises(Capybara::ModalNotFound, *error_classes) do
        accept_alert(&block)
      end
    end

    def swallow_click_failure
      yield
    rescue *(chrome? ?
               [Capybara::Cuprite::MouseEventFailed] :
               [Selenium::WebDriver::Error::ElementClickInterceptedError])
    end

    ##### TESTS #####

    def test_expands
      visit_preview(:default)
      activate_at_path("src")

      assert_path "src", "button.rb"
      assert_path "src", "icon_button.rb"

      node_at_path("src").tap do |node|
        assert_equal "true", node["aria-expanded"]
      end
    end

    def test_disabled_nodes_still_expandable
      visit_preview(:links, disabled: true)

      refute_path("Cloud Services", "OpenProject")
      expand_at_path("Cloud Services")
      assert_path("Cloud Services", "OpenProject")
      collapse_at_path("Cloud Services")
      refute_path("Cloud Services", "OpenProject")
    end

    def test_automatically_expands_all_ancestors
      visit_preview(:auto_expansion)

      assert node_at_path("Level 1", "Level 2", "Level 3", "Level 4")
    end

    # This explicitly tests the MutationObserver in tree_view.ts that listens for expanded nodes
    def test_automatically_expands_all_ancestors_when_async_items_have_expanded_child
      visit_preview(:async_alpha, nested_children_expanded: true)

      activate_at_path("primer")
      assert node_at_path("primer", "alpha", "action_menu", "heading.rb")
    end

    def test_collapses
      visit_preview(:default)
      activate_at_path("src")

      node_at_path("src").tap do |node|
        assert_equal "true", node["aria-expanded"]
      end

      # should collapse
      activate_at_path("src")

      refute_path "src", "button.rb"
      refute_path "src", "icon_button.rb"

      node_at_path("src").tap do |node|
        assert_equal "false", node["aria-expanded"]
      end
    end

    def test_expanded_and_collapsed_icons
      visit_preview(:default)

      assert_selector "#{selector_for("src")} .TreeViewItemVisual svg.octicon-file-directory-fill"
      activate_at_path("src")
      assert_selector "#{selector_for("src")} .TreeViewItemVisual svg.octicon-file-directory-open-fill"
    end

    def test_current
      visit_preview(:default)

      refute current_node
      activate_at_path("src")

      assert current_node
      assert_equal label_of(current_node), "icon_button.rb"
    end

    def test_first_item_tabbable_when_no_current
      visit_preview(:default)

      assert_path_tabbable("src")
    end

    def test_disabled_first_item_tabbable_when_no_current
      visit_preview(:default, disabled: true)

      assert_path_tabbable("src")
    end

    def test_current_item_tabbable
      visit_preview(:default, expanded: true)

      assert_path_tabbable("src", "icon_button.rb")
    end

    def test_tab_selects_current_item
      visit_preview(:default, expanded: true)

      refute label_of(active_element)

      keyboard.type(:tab)

      assert_equal label_of(active_element), "icon_button.rb"
      assert_path_selected("src", "icon_button.rb")
    end

    def test_tab_selects_disabled_current_item
      visit_preview(:default, expanded: true, disabled: true)

      refute label_of(active_element)

      keyboard.type(:tab)

      assert_equal label_of(active_element), "icon_button.rb"
      assert_path_selected("src", "icon_button.rb")
    end

    def test_tree_tabbable_after_parent_of_focused_item_is_collapsed
      visit_preview(:default, expanded: true)

      keyboard.type(:tab)
      assert_path_selected("src", "icon_button.rb")

      activate_at_path("src")

      # collapsed node now tabbable
      assert_path_tabbable("src")
    end

    def test_sub_tree_node_links_navigate
      visit_preview(:links)

      assert_window_opened(to: "https://en.wikipedia.org/wiki/Cloud_computing") do
        activate_at_path("Cloud Services")
      end

      # check that clicking did not expand
      refute_path "Cloud Services", "OpenProject"
      refute_path "Cloud Services", "Hetzner"
    end

    def test_disabled_sub_tree_node_links_do_not_navigate
      visit_preview(:links, disabled: true)

      refute_window_opened do
        activate_at_path("Cloud Services")
      end
    end

    def test_leaf_node_links_navigate
      visit_preview(:links, expanded: true)

      assert_window_opened(to: "https://www.openproject.org/") do
        activate_at_path("Cloud Services", "OpenProject")
      end
    end

    def test_disabled_leaf_node_links_do_not_navigate
      visit_preview(:links, expanded: true, disabled: true)

      refute_window_opened do
        activate_at_path("Cloud Services", "OpenProject")
      end
    end

    def test_sub_tree_node_buttons_alert
      visit_preview(:buttons)

      accept_alert("Shhhh") do
        activate_at_path("Secrets")
      end

      # check that clicking did not expand
      refute_path "Secrets", "Life and the universe"
      refute_path "Secrets", "Secret ingredient"
    end

    def test_disabled_sub_tree_node_buttons_do_not_alert
      visit_preview(:buttons, disabled: true)

      refute_alert do
        activate_at_path("Secrets")
      end
    end

    def test_leaf_node_buttons_alert
      visit_preview(:buttons, expanded: true)

      accept_alert("42") do
        activate_at_path("Secrets", "Life and the universe")
      end
    end

    def test_disabled_leaf_node_buttons_do_not_alert
      visit_preview(:buttons, expanded: true, disabled: true)

      refute_alert do
        activate_at_path("Secrets", "Life and the universe")
      end
    end

    ##### KEYBOARD NAVIGATION #####

    def test_expands_on_enter
      visit_preview(:default)

      keyboard.type(:tab, :enter)
      assert_path("src", "button.rb")
    end

    def test_collapses_on_enter
      visit_preview(:default)

      keyboard.type(:tab, :enter)
      assert_path("src", "button.rb")

      keyboard.type(:enter)
      refute_path("src", "button.rb")
    end

    def test_expands_on_right_arrow
      visit_preview(:default)

      keyboard.type(:tab, :right)
      assert_path("src", "button.rb")
    end

    def test_disabled_node_expands_on_right_arrow
      visit_preview(:default, disabled: true)

      keyboard.type(:tab, :right)
      assert_path("src", "button.rb")
    end

    def test_collapses_on_left_arrow
      visit_preview(:default)

      keyboard.type(:tab, :right)
      assert_path("src", "button.rb")

      keyboard.type(:left)
      refute_path("src", "button.rb")
    end

    def test_disabled_node_collapses_on_left_arrow
      visit_preview(:default, disabled: true)

      keyboard.type(:tab, :right)
      assert_path("src", "button.rb")

      keyboard.type(:left)
      refute_path("src", "button.rb")
    end

    def test_right_arrow_moves_focus_to_first_child_when_already_expanded
      visit_preview(:auto_expansion)

      keyboard.type(:tab)
      assert_equal label_of(active_element), "Level 1"

      keyboard.type(:right)
      assert_equal label_of(active_element), "Level 2"

      keyboard.type(:right)
      assert_equal label_of(active_element), "Level 3"

      keyboard.type(:right)
      assert_equal label_of(active_element), "Level 4"
    end

    def test_right_arrow_does_nothing_on_end_node
      visit_preview(:auto_expansion)

      keyboard.type(:tab, :right, :right, :right)
      assert_equal label_of(active_element), "Level 4"

      keyboard.type(:right)
      assert_equal label_of(active_element), "Level 4"
    end

    def test_right_arrow_moves_focus_to_loading_indicator_while_sub_tree_is_loading
      visit_preview(:loading_spinner)

      keyboard.type(:tab, :enter)
      assert_path("primer", "loader")

      keyboard.type(:right)
      assert_path_selected("primer", "loader")
    end

    def test_left_arrow_moves_focus_to_parent_from_loading_indicator_while_sub_tree_is_loading
      visit_preview(:loading_spinner)

      keyboard.type(:tab, :enter)
      assert_path("primer", "loader")

      keyboard.type(:right, :left)
      assert_path_selected("primer")
    end

    def test_right_arrow_moves_focus_to_failure_message_after_loading_fails
      visit_preview(:loading_spinner, simulate_failure: true)

      keyboard.type(:tab, :enter)
      assert_selector "#{selector_for("primer", "failure_msg")} .TreeViewFailureMessage", text: "Something went wrong"

      keyboard.type(:right)
      assert_path_selected("primer", "failure_msg")
    end

    def test_left_arrow_moves_focus_to_parent_when_focused_on_child_leaf_node
      visit_preview(:default, expanded: true)

      keyboard.type(:tab)
      assert_equal label_of(active_element), "icon_button.rb"

      keyboard.type(:left)
      assert_equal label_of(active_element), "src"
    end

    def test_left_arrow_moves_focus_to_parent_when_focused_on_closed_child_sub_tree_node
      visit_preview(:auto_expansion)

      keyboard.type(:tab, :right, :right)
      assert_equal label_of(active_element), "Level 3"

      # close Level 3 without losing focus, then verify a second left arrow
      # press moves focus to the parent instead of doing nothing
      keyboard.type(:left)
      assert_equal label_of(active_element), "Level 3"
      refute_path("Level 1", "Level 2", "Level 3", "Level 4")

      keyboard.type(:left)
      assert_equal label_of(active_element), "Level 2"
    end

    def test_left_arrow_does_nothing_on_closed_root_node
      visit_preview(:default)

      keyboard.type(:tab)
      assert_equal label_of(active_element), "src"

      keyboard.type(:left)
      assert_equal label_of(active_element), "src"
    end

    def test_left_arrow_does_nothing_on_root_leaf_node
      visit_preview(:default)

      keyboard.type(:tab, :down)
      assert_equal label_of(active_element), "action_menu.rb"

      keyboard.type(:left)
      assert_equal label_of(active_element), "action_menu.rb"
    end

    def test_arrow_down_selects_next_visible_node
      visit_preview(:default)

      keyboard.type(:tab, :down)

      assert_equal label_of(active_element), "action_menu.rb"
      assert_path_selected("action_menu.rb")
    end

    def test_arrow_up_selects_previous_visible_node
      visit_preview(:default)

      keyboard.type(:tab, :down)

      assert_equal label_of(active_element), "action_menu.rb"
      assert_path_selected("action_menu.rb")

      keyboard.type(:up)

      assert_equal label_of(active_element), "src"
      assert_path_selected("src")
    end

    def test_arrow_down_selects_expanded_item
      visit_preview(:default)

      keyboard.type(:tab, :enter, :down)

      assert_equal label_of(active_element), "button.rb"
      assert_path_selected("src", "button.rb")
    end

    def test_arrow_down_moves_past_a_collapsed_node_inside_a_modal_dialog
      # regression test for #OP-18026
      visit_preview(:in_modal_dialog)
      click_button("Open")

      keyboard.type(:tab)
      assert_equal label_of(active_element), "Before"

      keyboard.type(:down)
      assert_equal label_of(active_element), "Collapsed parent"

      keyboard.type(:down)
      assert_equal label_of(active_element), "After"
    end

    def test_arrow_up_reaches_a_collapsed_node_inside_a_modal_dialog
      # regression test for #OP-18026
      visit_preview(:in_modal_dialog)
      click_button("Open")

      activate_at_path("After")
      assert_equal label_of(active_element), "After"

      keyboard.type(:up)
      assert_equal label_of(active_element), "Collapsed parent"
    end

    def test_home_moves_focus_to_first_node_inside_a_modal_dialog
      # regression test for #OP-18026
      visit_preview(:in_modal_dialog)
      click_button("Open")

      activate_at_path("After")
      assert_equal label_of(active_element), "After"

      keyboard.type(:home)
      assert_equal label_of(active_element), "Before"
    end

    def test_end_moves_focus_to_last_node_inside_a_modal_dialog
      # regression test for #OP-18026
      visit_preview(:in_modal_dialog)
      click_button("Open")

      keyboard.type(:tab)
      assert_equal label_of(active_element), "Before"

      keyboard.type(:end)
      assert_equal label_of(active_element), "After"
    end

    def test_sub_tree_node_links_navigate_on_enter
      visit_preview(:links)

      assert_window_opened(to: "https://en.wikipedia.org/wiki/Cloud_computing") do
        keyboard.type(:tab, :enter)
      end

      # check that clicking did not expand
      refute_path "Cloud Services", "OpenProject"
      refute_path "Cloud Services", "Hetzner"
    end

    def test_sub_tree_node_links_navigate_on_space
      visit_preview(:links)

      assert_window_opened(to: "https://en.wikipedia.org/wiki/Cloud_computing") do
        keyboard.type(:tab, :space)
      end

      # check that clicking did not expand
      refute_path "Cloud Services", "OpenProject"
      refute_path "Cloud Services", "Hetzner"
    end

    def test_sub_tree_node_buttons_alert_on_enter
      visit_preview(:buttons)

      accept_alert("Shhhh") do
        keyboard.type(:tab, :enter)
      end

      # check that clicking did not expand
      refute_path "Secrets", "Life and the universe"
      refute_path "Secrets", "Secret ingredient"
    end

    def test_sub_tree_node_buttons_alert_on_space
      visit_preview(:buttons)

      accept_alert("Shhhh") do
        keyboard.type(:tab, :space)
      end

      # check that clicking did not expand
      refute_path "Secrets", "Life and the universe"
      refute_path "Secrets", "Secret ingredient"
    end

    def test_leaf_node_links_navigate_on_enter
      visit_preview(:links, expanded: true)

      assert_window_opened(to: "https://www.openproject.org/") do
        keyboard.type(:tab, :down, :enter)
      end
    end

    def test_leaf_node_links_navigate_on_space
      visit_preview(:links, expanded: true)

      assert_window_opened(to: "https://www.openproject.org/") do
        keyboard.type(:tab, :down, :space)
      end
    end

    def test_leaf_node_buttons_alert_on_enter
      visit_preview(:buttons, expanded: true)

      accept_alert("42") do
        keyboard.type(:tab, :down, :enter)
      end
    end

    def test_leaf_node_buttons_alert_on_space
      visit_preview(:buttons, expanded: true)

      accept_alert("42") do
        keyboard.type(:tab, :down, :space)
      end
    end

    ##### LOADERS #####

    def test_loading_spinner
      visit_preview(:loading_spinner)

      activate_at_path("primer")

      # assert loader appears and is subsequently replaced
      assert_selector "#{selector_for("primer", "loader")} svg"
      assert_selector "#{selector_for("primer", "alpha")}"

      # assert loader is gone
      refute_selector "#{selector_for("primer", "loader")}"
    end

    def test_selecting_spinner_causes_selection_to_move_to_first_loaded_node
      visit_preview(:loading_spinner)

      keyboard.type(:tab, :enter)
      assert_path("primer", "loader")
      keyboard.type(:down)

      assert_path_selected("primer", "alpha")
    end

    def test_loading_spinner_failure
      visit_preview(:loading_spinner, simulate_failure: true)

      activate_at_path("primer")

      assert_selector "#{selector_for("primer", "failure_msg")} .TreeViewFailureMessage", text: "Something went wrong"
    end

    def test_loading_spinner_retry_after_failure
      visit_preview(:loading_spinner, simulate_failure: true)

      activate_at_path("primer")
      assert_selector "#{selector_for("primer", "failure_msg")} .TreeViewFailureMessage"

      remove_fail_param_from_fragment_src_for("primer")
      click_on("Retry")

      assert_path("primer", "alpha")
      refute_selector "#{selector_for("primer", "failure_msg")} .TreeViewFailureMessage"
    end

    def test_loading_failure_custom_message_retry
      visit_preview(:loading_failure_custom_message, text: "Could not load the folder", retry_button_label: "Try again")

      activate_at_path("primer")
      assert_selector "#{selector_for("primer", "failure_msg")} .TreeViewFailureMessage", text: "Could not load the folder"

      remove_fail_param_from_fragment_src_for("primer")
      click_on("Try again")

      assert_path("primer", "alpha")
      refute_selector "#{selector_for("primer", "failure_msg")} .TreeViewFailureMessage"
    end

    def test_empty_after_loading_spinner
      visit_preview(:loading_spinner, simulate_empty: true)

      activate_at_path("primer")
      refute_selector("tree-view-include-fragment") # wait for fragment to load

      assert_selector "#{selector_for("primer", "no_items")} .TreeViewItemContentText", text: I18n.t("tree_view.label_empty_sub_tree")
    end

    def test_loading_skeleton
      visit_preview(:loading_skeleton)

      activate_at_path("primer")

      # assert loader appears and is subsequently replaced
      assert_selector "#{selector_for("primer", "loader")} .SkeletonBox"
      assert_selector "#{selector_for("primer", "alpha")}"

      # assert loader is gone
      refute_selector "#{selector_for("primer", "loader")}"
    end

    def test_selecting_skeleton_causes_selection_to_move_to_first_loaded_node
      visit_preview(:loading_skeleton)

      keyboard.type(:tab, :enter)
      assert_path("primer", "loader")
      keyboard.type(:down)

      assert_path_selected("primer", "alpha")
    end

    def test_loading_skeleton_failure
      visit_preview(:loading_skeleton, simulate_failure: true)

      activate_at_path("primer")

      assert_selector "#{selector_for("primer", "loader")} .TreeViewFailureMessage", text: "Something went wrong"
    end

    def test_loading_skeleton_retry_after_failure
      visit_preview(:loading_skeleton, simulate_failure: true)

      activate_at_path("primer")
      assert_selector "#{selector_for("primer", "loader")} .TreeViewFailureMessage"

      remove_fail_param_from_fragment_src_for("primer")
      click_on("Retry")

      assert_path("primer", "alpha")
      refute_selector "#{selector_for("primer", "loader")} .TreeViewFailureMessage"
    end

    def test_empty_after_loading_skeleton
      visit_preview(:loading_skeleton, simulate_empty: true)

      activate_at_path("primer")

      assert_selector "#{selector_for("primer", "no_items")} .TreeViewItemContentText", text: I18n.t("tree_view.label_empty_sub_tree")
    end

    def test_empty
      visit_preview(:empty)

      activate_at_path("src")

      assert_selector "#{selector_for("src", "no_items")} .TreeViewItemContentText", text: I18n.t("tree_view.label_empty_sub_tree")
      assert_selector "#{selector_for("src", "no_items")}[aria-level='2']"
    end

    ##### JAVASCRIPT EVENTS #####

    def test_fires_event_before_activation
      visit_preview(:default)

      details = capture_event("treeViewBeforeNodeActivated") do
        activate_at_path("src")
      end

      assert details["node"]
      assert_equal details["type"], "sub-tree"
      assert_equal details["path"], ["src"]
      assert_equal details["checkedValue"], "false"
      assert_equal details["previousCheckedValue"], "false"
    end

    def test_canceling_activation_event_prevents_expansion
      visit_preview(:default)

      refute_path "src", "button.rb"

      capture_event("treeViewBeforeNodeActivated", cancel: true) do
        activate_at_path("src")
      end

      # src should still be collapsed
      refute_path "src", "button.rb"
    end

    def test_fires_activation_event
      visit_preview(:default)

      details = capture_event("treeViewNodeActivated") do
        activate_at_path("src")
      end

      assert details["node"]
      assert_equal details["type"], "sub-tree"
      assert_equal details["path"], ["src"]
      assert_equal details["checkedValue"], "false"
      assert_equal details["previousCheckedValue"], "false"
    end

    def test_fires_event_before_checking_single_variant
      visit_preview(:default, select_variant: :single)

      details = capture_event("treeViewBeforeNodeChecked") do
        activate_at_path("src")
      end

      assert_equal details.size, 1

      assert details[0]["node"]
      assert_equal details[0]["type"], "sub-tree"
      assert_equal details[0]["path"], ["src"]
      assert_equal details[0]["checkedValue"], "true"
      assert_equal details[0]["previousCheckedValue"], "false"
    end

    def test_canceling_check_event_prevents_checking_for_single_variant
      visit_preview(:default, select_variant: :single)

      refute_path_checked "src"

      capture_event("treeViewBeforeNodeChecked", cancel: true) do
        activate_at_path("src")
      end

      # src should still not be checked
      refute_path_checked "src"
    end

    def test_fires_check_event_after_single_variant
      visit_preview(:default, select_variant: :single)

      details = capture_event("treeViewNodeChecked") do
        activate_at_path("src")
      end

      assert_equal details.size, 1

      assert details[0]["node"]
      assert_equal details[0]["type"], "sub-tree"
      assert_equal details[0]["path"], ["src"]
      assert_equal details[0]["checkedValue"], "true"
      assert_equal details[0]["previousCheckedValue"], "false"
    end

    def test_single_select_with_duplicate_paths_selects_clicked_node
      visit_preview(:doubled_path)

      nodes = all(selector_for("action_menu.rb"))
      assert_equal 3, nodes.size

      nodes[1].click

      nodes[1].assert_matches_selector("[aria-checked='true']")
      nodes[0].assert_matches_selector("[aria-checked='false']")

      nodes[0].click

      nodes[0].assert_matches_selector("[aria-checked='true']")
      nodes[1].assert_matches_selector("[aria-checked='false']")
    end

    def test_single_select_with_duplicate_paths_selects_focused_node_on_keyboard
      visit_preview(:doubled_path)

      nodes = all(selector_for("action_menu.rb"))
      assert_equal 3, nodes.size

      # icon_button.rb has current: true so it owns tabindex=0. Sending keys directly
      # to a tabindex=-1 node is unreliable: focusZone redirects focus to the aria-current
      # item on focusin, so Space would land on the wrong node.
      # Start from icon_button.rb and navigate down with arrow keys instead.
      find("[aria-current]").send_keys(:down)
      keyboard.type(:down)
      keyboard.type(:space)

      nodes[1].assert_matches_selector("[aria-checked='true']")
      nodes[0].assert_matches_selector("[aria-checked='false']")

      keyboard.type(:up)
      keyboard.type(:space)

      nodes[0].assert_matches_selector("[aria-checked='true']")
      nodes[1].assert_matches_selector("[aria-checked='false']")
    end

    def test_fires_check_event_after_single_variant_toggle_off
      visit_preview(:default, select_variant: :single)

      activate_at_path("src")
      assert_path_checked "src"

      details = capture_event("treeViewNodeChecked") do
        activate_at_path("src")
      end

      assert_equal 1, details.size
      assert details[0]["node"]
      assert_equal details[0]["path"], ["src"]
      assert_equal details[0]["checkedValue"], "false"
      assert_equal details[0]["previousCheckedValue"], "true"
    end

    def test_keyboard_toggles_off_already_selected_single_variant
      visit_preview(:doubled_path)

      nodes = all(selector_for("action_menu.rb"))

      # Navigate from icon_button.rb (aria-current, tabindex=0) to nodes[0]
      find("[aria-current]").send_keys(:down)
      keyboard.type(:space)
      nodes[0].assert_matches_selector("[aria-checked='true']")

      keyboard.type(:space)
      nodes[0].assert_matches_selector("[aria-checked='false']")
    end

    def test_single_select_works_after_async_loading
      visit_preview(:async_alpha, select_variant: :single)

      # Select "primer" first, then expand to trigger async load
      activate_at_path("primer")
      expand_at_path("primer")

      # Wait for async content to appear but selection remains
      assert_path("primer", "alpha")
      assert_path_checked("primer")

      # Expand down to the leaf nodes
      expand_at_path("primer", "alpha")
      expand_at_path("primer", "alpha", "action_menu")

      # Select first leaf
      activate_at_path("primer", "alpha", "action_menu", "group.rb")
      assert_path_checked("primer", "alpha", "action_menu", "group.rb")
      refute_path_checked("primer")
    end

    def test_fires_event_before_checking
      visit_preview(:default, select_variant: :multiple)

      details = capture_event("treeViewBeforeNodeChecked") do
        check_at_path("src")
      end

      assert_equal details.size, 3

      assert details[0]["node"]
      assert_equal details[0]["type"], "sub-tree"
      assert_equal details[0]["path"], ["src"]
      assert_equal details[0]["checkedValue"], "true"
      assert_equal details[0]["previousCheckedValue"], "false"
    end

    def test_canceling_check_event_prevents_checking
      visit_preview(:default, select_variant: :multiple)

      refute_path_checked "src"

      capture_event("treeViewBeforeNodeChecked", cancel: true) do
        check_at_path("src")
      end

      # src should still not be checked
      refute_path_checked "src"
    end

    def test_fires_check_event
      visit_preview(:default, select_variant: :multiple)

      details = capture_event("treeViewNodeChecked") do
        check_at_path("src")
      end

      assert_equal details.size, 3

      assert details[0]["node"]
      assert_equal details[0]["type"], "sub-tree"
      assert_equal details[0]["path"], ["src"]
      assert_equal details[0]["checkedValue"], "true"
      assert_equal details[0]["previousCheckedValue"], "false"
    end

    def test_js_api_expand_at_path
      visit_preview(:playground)

      evaluate_multiline_script(<<~JS)
        document.querySelector('tree-view').expandAtPath(["primer", "alpha", "action_menu"])
      JS

      assert node_at_path("primer", "alpha", "action_menu", "heading.rb")
    end

    ##### CHECKBOX BEHAVIOR #####

    def test_activation_checks_sub_tree_node
      visit_preview(:playground, select_variant: :multiple)

      refute_path_checked "primer"

      activate_at_path("primer")
      assert_path_checked "primer"
    end

    def test_activation_checks_leaf_node
      visit_preview(:playground, select_variant: :multiple)

      expand_at_path("primer")
      expand_at_path("primer", "alpha")
      refute_path_checked "primer", "alpha", "action_bar.pcss"

      activate_at_path("primer", "alpha", "action_bar.pcss")
      assert_path_checked "primer", "alpha", "action_bar.pcss"
    end

    def test_space_checks_sub_tree_node
      visit_preview(:playground, select_variant: :multiple)

      refute_path_checked "primer"

      keyboard.type(:tab, :space)
      assert_path_checked "primer"
    end

    def test_space_checks_leaf_node
      visit_preview(:playground, select_variant: :multiple)

      keyboard.type(:tab, :right, :down, :right)
      assert_path "primer", "alpha", "action_bar.pcss"
      refute_path_checked "primer", "alpha", "action_bar.pcss"

      keyboard.type(:down, :down, :space)
      assert_path_checked "primer", "alpha", "action_bar.pcss"
    end

    def test_enter_checks_sub_tree_node
      visit_preview(:playground, select_variant: :multiple)

      refute_path_checked "primer"

      keyboard.type(:tab, :enter)
      assert_path_checked "primer"
    end

    def test_enter_checks_leaf_node
      visit_preview(:playground, select_variant: :multiple)

      keyboard.type(:tab, :right, :down, :right)
      assert_path "primer", "alpha", "action_bar.pcss"
      refute_path_checked "primer", "alpha", "action_bar.pcss"

      keyboard.type(:down, :down, :enter)
      assert_path_checked "primer", "alpha", "action_bar.pcss"
    end

    def test_checking_sub_tree_node_checks_all_children
      visit_preview(:default, expanded: true, select_variant: :multiple)

      assert_path "src", "button.rb"
      refute_path_checked "src", "button.rb"

      assert_path "src", "button.rb"
      refute_path_checked "src", "icon_button.rb"

      check_at_path("src")

      assert_path_checked "src"
      assert_path_checked "src", "button.rb"
      assert_path_checked "src", "icon_button.rb"
    end

    def test_unchecking_sub_tree_child_results_in_mixed_parent
      visit_preview(:default, expanded: true, select_variant: :multiple)

      check_at_path("src")
      assert_path_checked "src"

      check_at_path("src", "button.rb")  # uncheck
      assert_path_checked "src", value: :mixed
      refute_path_checked "src", "button.rb"
      assert_path_checked "src", "icon_button.rb"
    end

    def test_checking_deeply_nested_child_results_in_all_mixed_ancestors
      visit_preview(:playground, expanded: true, select_variant: :multiple)

      check_at_path("primer", "alpha", "action_bar", "item.rb")

      assert_path_checked "primer", value: :mixed
      assert_path_checked "primer", "alpha", value: :mixed
      assert_path_checked "primer", "alpha", "action_bar", value: :mixed
      assert_path_checked "primer", "alpha", "action_bar", "item.rb"
    end

    def test_self_select_strategy_does_not_check_parent
      visit_preview(:playground, expanded: true, select_variant: :multiple, select_strategy: :self)

      check_at_path("primer", "alpha", "action_bar", "item.rb")

      refute_path_checked "primer", value: :true_or_mixed
      refute_path_checked "primer", "alpha", value: :true_or_mixed
      refute_path_checked "primer", "alpha", "action_bar", value: :true_or_mixed

      assert_path_checked "primer", "alpha", "action_bar", "item.rb"
    end

    def test_self_select_strategy_checking_sub_tree_does_not_check_children
      visit_preview(:playground, expanded: true, select_variant: :multiple, select_strategy: :self)

      check_at_path("primer", "alpha", "action_bar")

      refute_path_checked "primer", "alpha", "action_bar", "divider.rb", value: :true_or_mixed
      refute_path_checked "primer", "alpha", "action_bar", "item.rb", value: :true_or_mixed

      assert_path_checked "primer", "alpha", "action_bar"
    end

    def test_form_submission
      visit_preview(:form_input, expanded: true, route_format: :json)

      assert_path_checked "src", "button.rb"
      check_at_path("action_menu.rb")

      find("button[type=submit]").click

      # for some reason the JSON response is wrapped in HTML, I have no idea why
      response = JSON.parse(find("pre").text)

      assert_equal "{\"path\":[\"src\",\"button.rb\"],\"nodeId\":\"src-button-rb\",\"value\":\"1\"}", response.dig("form_params", "folder_structure", 0)
      assert_equal "{\"path\":[\"action_menu.rb\"],\"nodeId\":\"action-menu-rb\",\"value\":\"3\"}", response.dig("form_params", "folder_structure", 1)
    end

    def test_initial_form_state
      visit_preview(:form_input, expanded: true, route_format: :json)

      assert_path_checked "src", "button.rb"

      find("button[type=submit]").click

      # for some reason the JSON response is wrapped in HTML, I have no idea why
      response = JSON.parse(find("pre").text)

      assert_equal "{\"path\":[\"src\",\"button.rb\"],\"nodeId\":\"src-button-rb\",\"value\":\"1\"}", response.dig("form_params", "folder_structure", 0)
    end

    def test_form_state_updates_when_checked_nodes_are_inserted
      visit_preview(:form_input, expanded: true, route_format: :json)

      evaluate_multiline_script(<<~JS)
        const tree = document.querySelector("tree-view")
        const checkedNode = tree.querySelector("[role=treeitem][aria-checked=true]")
        const clone = checkedNode.closest("li").cloneNode(true)
        const clonedTreeItem = clone.querySelector("[role=treeitem]")

        clonedTreeItem.removeAttribute("id")
        clonedTreeItem.removeAttribute("data-node-id")
        clonedTreeItem.removeAttribute("data-value")
        clonedTreeItem.setAttribute("data-path", JSON.stringify(["async.rb"]))

        tree.querySelector(":scope > ul").append(clone)
      JS

      assert_selector("[data-target='tree-view.formInputContainer'] input", count: 2, visible: :all)

      find("button[type=submit]").click

      response = JSON.parse(find("pre").text)

      assert_includes response.dig("form_params", "folder_structure"), "{\"path\":[\"async.rb\"]}"
    end

    def test_form_state_updates_when_checked_nodes_are_removed
      visit_preview(:form_input, expanded: true, route_format: :json)

      assert_selector("[data-target='tree-view.formInputContainer'] input", count: 1, visible: :all)

      evaluate_multiline_script(<<~JS)
        const tree = document.querySelector("tree-view")
        const checkedNode = tree.querySelector("[role=treeitem][aria-checked=true]")

        checkedNode.closest("li").remove()
      JS

      assert_selector("[data-target='tree-view.formInputContainer'] input", count: 0, visible: :all)

      find("button[type=submit]").click

      response = JSON.parse(find("pre").text)

      assert_nil response.dig("form_params", "folder_structure")
    end

    def test_form_submission_with_single_select_variant
      visit_preview(:form_input, expanded: true, select_variant: :single, route_format: :json)

      assert_path_checked "src", "button.rb"
      activate_at_path("action_menu.rb")

      find("button[type=submit]").click

      # for some reason the JSON response is wrapped in HTML, I have no idea why
      response = JSON.parse(find("pre").text)

      assert_equal "{\"path\":[\"action_menu.rb\"],\"nodeId\":\"action-menu-rb\",\"value\":\"3\"}", response.dig("form_params", "folder_structure", 0)
    end

    def test_initial_form_state_for_single_select
      visit_preview(:form_input, expanded: true, route_format: :json)

      assert_path_checked "src", "button.rb"

      find("button[type=submit]").click

      # for some reason the JSON response is wrapped in HTML, I have no idea why
      response = JSON.parse(find("pre").text)

      assert_equal "{\"path\":[\"src\",\"button.rb\"],\"nodeId\":\"src-button-rb\",\"value\":\"1\"}", response.dig("form_params", "folder_structure", 0)
    end

    def test_form_payload_includes_node_id_when_present
      visit_preview(:form_input, expanded: true, select_variant: :single, route_format: :json)

      activate_at_path("action_menu.rb")

      find("button[type=submit]").click

      response = JSON.parse(find("pre").text)

      assert_equal "{\"path\":[\"action_menu.rb\"],\"nodeId\":\"action-menu-rb\",\"value\":\"3\"}", response.dig("form_params", "folder_structure", 0)
    end

    def test_single_select_with_special_character
      visit_preview(:form_input, expanded: true, select_variant: :single, route_format: :json)

      assert_path_checked "src", "button.rb"
      activate_at_path("Docs & legal requirements")
      assert_path_checked "Docs & legal requirements"

      find("button[type=submit]").click

      # for some reason the JSON response is wrapped in HTML, I have no idea why
      response = JSON.parse(find("pre").text)

      assert_equal "{\"path\":[\"Docs & legal requirements\"],\"nodeId\":\"docs\",\"value\":\"4\"}", response.dig("form_params", "folder_structure", 0)
    end

    def test_single_select_form_submission_after_async_loading
      visit_preview(:async_form_input, route_format: :json)

      # Expand "primer" to trigger async load
      activate_at_path("primer")
      assert_path_checked("primer")
      expand_at_path("primer")

      # Wait for async content
      assert_path("primer", "alpha")

      # Expand down to leaf nodes
      expand_at_path("primer", "alpha")
      expand_at_path("primer", "alpha", "action_menu")

      # Select a leaf — "primer" sub-tree should be deselected
      activate_at_path("primer", "alpha", "action_menu", "group.rb")
      assert_path_checked("primer", "alpha", "action_menu", "group.rb")
      refute_path_checked("primer")

      find("button[type=submit]").click

      response = JSON.parse(find("pre").text)

      assert_equal 1, response.dig("form_params", "folder_structure").size
      assert_equal "{\"path\":[\"primer\",\"alpha\",\"action_menu\",\"group.rb\"]}", response.dig("form_params", "folder_structure", 0)
    end

    def test_multi_select_form_submission_after_async_loading
      visit_preview(:async_form_input, select_variant: :multiple, route_format: :json)

      check_at_path("primer")
      expand_at_path("primer")

      # Wait for async content
      assert_path("primer", "alpha")

      expand_at_path("primer", "alpha")
      expand_at_path("primer", "alpha", "action_menu")

      # Check two leaf nodes independently (select_strategy: :self means no cascade)
      check_at_path("primer", "alpha", "action_menu", "group.rb")
      check_at_path("primer", "alpha", "action_menu", "heading.rb")

      find("button[type=submit]").click

      response = JSON.parse(find("pre").text)
      payloads = response.dig("form_params", "folder_structure")

      assert_equal 3, payloads.size
      assert_includes payloads, "{\"path\":[\"primer\"]}"
      assert_includes payloads, "{\"path\":[\"primer\",\"alpha\",\"action_menu\",\"group.rb\"]}"
      assert_includes payloads, "{\"path\":[\"primer\",\"alpha\",\"action_menu\",\"heading.rb\"]}"
    end

    def test_keyboard_focus_moves_to_parent_when_include_fragment_with_role_treeitem_is_collapsed
      visit_preview(:loading_spinner)

      # Tab to focus the tree view
      keyboard.type(:tab)

      # Enter to expand the spinner node (which includes an include-fragment with role="treeitem")
      keyboard.type(:enter)

      # Verify that the include-fragment has role="treeitem" when expanded
      assert_selector "tree-view-include-fragment[role=treeitem]"

      # Wait for the loader to be replaced
      assert_path("primer", "alpha")

      # Navigate to a child node
      keyboard.type(:down)
      assert_path_selected("primer", "alpha")

      # Now collapse the parent node using arrow keys while focus is on child
      keyboard.type(:up) # go back to parent
      keyboard.type(:left) # collapse

      # Focus should move to the parent node and it should be tabbable
      assert_path_selected("primer")
      assert_path_tabbable("primer")
    end
  end
end
