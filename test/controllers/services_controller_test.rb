require "test_helper"

class ServicesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create(:user)
    sign_in_as @user
  end

  teardown do
    FakeTmdb.unreachable = false
  end

  test "my services page shows mine first, then the most popular, with the rest tucked away" do
    @user.update_service_ids([ 15 ])

    get services_path

    assert_response :success
    assert_select "h1", "My services"
    assert_equal [ "Hulu" ], service_names("h2:contains('Yours') + ul")
    popular = service_names("h2:contains('Popular in the US') + ul")
    assert_equal ServicesController::POPULAR, popular.size
    assert_equal [ "Netflix", "Disney Plus", "Amazon Video" ], popular.first(3)
    assert_select "#more_services.collapse li", count: 4
    assert_select "button[data-bs-toggle=collapse]", text: "Show all services (4 more)"
    assert_select "input[type=checkbox][name='service_ids[]'][value='15'][checked]"
    assert_select "input[type=checkbox][name='service_ids[]'][value='8']:not([checked])"
    assert_select "a[href='https://www.justwatch.com/']", text: "JustWatch"
  end

  test "a service of mine from the long tail still shows up top" do
    @user.update_service_ids([ 258 ])

    get services_path

    assert_equal [ "Criterion Channel" ], service_names("h2:contains('Yours') + ul")
    assert_select "#more_services input[value='258']", count: 0
  end

  test "with none picked yet, it's just the services" do
    get services_path

    assert_select "h2", text: "Yours", count: 0
    assert_select "input[type=checkbox][checked]", count: 0
  end

  test "saving replaces my services" do
    @user.update_service_ids([ 15 ])

    patch services_path, params: { service_ids: [ "", "8", "2" ] }

    assert_redirected_to services_path
    assert_equal "Saved your services.", flash[:notice]
    assert_equal [ 2, 8 ], @user.service_ids.sort
  end

  test "unticking everything clears my services" do
    @user.update_service_ids([ 15 ])

    patch services_path, params: { service_ids: [ "" ] }

    assert_empty @user.service_ids
  end

  test "saving goes back to the list I came from, but never off the site" do
    list = create(:list, members: [ @user ])

    get services_path(return_to: list_path(list))
    assert_select "input[type=hidden][name=return_to][value=?]", list_path(list)

    patch services_path, params: { service_ids: [ "8" ], return_to: list_path(list) }
    assert_redirected_to list_path(list)

    patch services_path, params: { service_ids: [ "8" ], return_to: "https://example.com/" }
    assert_redirected_to services_path
  end

  test "when TMDB can't be reached, there's nothing to untick by mistake" do
    @user.update_service_ids([ 15 ])
    FakeTmdb.unreachable = true

    get services_path

    assert_select "p", text: "Couldn't load the services just now. Please try again in a bit."
    assert_select "main form", count: 0
  end

  test "signing in is required" do
    delete session_path

    get services_path
    assert_redirected_to new_session_path
  end

  test "the account menu links to my services" do
    get root_path

    assert_select ".dropdown-menu a[href=?]", services_path, text: "My services"
  end

  private
    def service_names(list)
      css_select("#{list} li").map { |row| row.text.squish }
    end
end
