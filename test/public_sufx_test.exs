defmodule PublicSufx.PublicSufxTest do
  use ExUnit.Case

  import PublicSufx

  doctest PublicSufx

  test_cases_prevailing_private = [
    {"exact match", "foo.github.io", "github.io"},
    {"wildcard", "foo.bar.elb.amazonaws.com", "*.elb.amazonaws.com"}
  ]

  for {rule_type, input, expected} <-
        test_cases_prevailing_private do
    @input input
    @expected expected

    test "`prevailing_rule` (#{rule_type})" do
      assert prevailing_rule(@input) == @expected
    end
  end

  test_cases_prevailing = [
    {"leading dot", ".com", nil},
    {"unlisted TLD", "example", "*"},
    {"unlisted TLD", "example.example", "*"},
    {"TLD with only 1 rule", "biz", "biz"},
    {"TLD with only 1 rule", "domain.biz", "biz"},
    {"TLD with some 2-level rules", "uk.com", "uk.com"},
    {"TLD with some 2-level rules", "example.uk.com", "uk.com"},
    {"TLD with only 1 (wildcard) rule", "mm", "*"},
    {"TLD with only 1 (wildcard) rule", "c.mm", "*.mm"},
    {"TLD with only 1 (wildcard) rule", "b.c.mm", "*.mm"},
    {"more complex TLD", "kyoto.jp", "kyoto.jp"},
    {"more complex TLD", "test.kyoto.jp", "kyoto.jp"},
    {"more complex TLD", "ide.kyoto.jp", "ide.kyoto.jp"},
    {"more complex TLD", "b.ide.kyoto.jp", "ide.kyoto.jp"},
    {"more complex TLD", "a.b.ide.kyoto.jp", "ide.kyoto.jp"},
    {"more complex TLD", "c.kobe.jp", "*.kobe.jp"},
    {"more complex TLD", "b.c.kobe.jp", "*.kobe.jp"},
    {"more complex TLD", "city.kobe.jp", "!city.kobe.jp"},
    {"more complex TLD", "www.city.kobe.jp", "!city.kobe.jp"},
    {"TLD with a wildcard rule and exceptions", "ck", "*"},
    {"TLD with a wildcard rule and exceptions", "test.ck", "*.ck"},
    {"TLD with a wildcard rule and exceptions", "b.test.ck", "*.ck"},
    {"TLD with a wildcard rule and exceptions", "www.ck", "!www.ck"},
    {"TLD with a wildcard rule and exceptions", "www.www.ck", "!www.ck"}
  ]

  for {rule_type, input, expected_output} <- test_cases_prevailing do
    @input input
    @expected_output expected_output

    test "`prevailing_rule` returns `#{to_string(expected_output)}` if passed `#{input}` (#{rule_type})" do
      assert prevailing_rule(@input) == @expected_output
    end
  end

  test "unicode domains are correctly NFKC normalized when punycoding them" do
    # Both of these strings are different unicode forms of "ábc.co.uk".
    # The example came from:
    # ftp://ftp.unicode.org/Public/UNIDATA/NormalizationTest.txt
    # (see LATIN SMALL LETTER A WITH ACUTE)
    normalized_form = "\u00E1bc.co.uk"
    alternate_form = "\u0061\u0301bc.co.uk"

    assert alternate_form != normalized_form
    assert roundtrip_through_punycoding(alternate_form) == normalized_form
    assert roundtrip_through_punycoding(normalized_form) == normalized_form
  end

  describe "input normalization" do
    test "case and a trailing dot don't change the result" do
      assert public_suffix?("GITHUB.IO")
      assert public_suffix?("github.io.")
      refute public_suffix?("FOO.GITHUB.IO.")
      assert public_suffix("foo.github.io.") == "github.io"
      assert prevailing_rule("Foo.GitHub.IO.") == "github.io"
    end

    test "IDNA dot variants separate labels" do
      refute public_suffix?("foo。github。io")
      assert public_suffix?("pvt。k12.ma.us")
      assert public_suffix("foo．github｡io") == "github.io"
      assert prevailing_rule("foo。github.io") == "github.io"
    end

    test "unicode input is NFKC normalized" do
      assert public_suffix?(:unicode.characters_to_nfd_binary("aéroport.ci"))
      # fullwidth "github"
      assert public_suffix?("ｇｉｔｈｕｂ.io")
    end

    test "invalid input" do
      for domain <- ["", ".", ".com", "。com", "com..", "foo.com..", "com.。", "com…", <<0xFF, ".com">>] do
        assert public_suffix(domain) == nil
        assert prevailing_rule(domain) == nil
        refute public_suffix?(domain)
      end
    end

    test "invalid UTF-8 right after a pictographic character is invalid input" do
      # Up to OTP 29.1 :unicode.characters_to_nfkc_binary/1 raises for these instead of returning an error
      for prefix <- ["©", "®", "👨", "👨\u200D", "foo.👨"], invalid <- [<<0xFF>>, <<0xC3>>, <<0xED, 0xA0, 0x80>>] do
        domain = prefix <> invalid <> ".com"
        assert public_suffix(domain) == nil
        assert prevailing_rule(domain) == nil
        refute public_suffix?(domain)
      end
    end

    test "pictographic characters are valid input" do
      assert public_suffix("👨.com") == "com"
      assert public_suffix("👨\u200D👩.github.io") == "github.io"
      assert prevailing_rule("©.com") == "com"
    end
  end

  describe "long input" do
    test "over 4096 bytes is invalid" do
      domain = String.duplicate("a.", 2047) <> "com"
      assert byte_size(domain) == 4097
      assert public_suffix(domain) == nil
      assert prevailing_rule(domain) == nil
      refute public_suffix?(domain)
    end

    test "up to 4096 bytes is matched normally" do
      prefix = String.duplicate("a.", 2030)
      assert byte_size(prefix <> "foo.bar.elb.amazonaws.com") <= 4096
      assert public_suffix(prefix <> "b.c.kobe.jp") == "c.kobe.jp"
      assert public_suffix(prefix <> "www.city.kobe.jp") == "kobe.jp"
      assert prevailing_rule(prefix <> "foo.bar.elb.amazonaws.com") == "*.elb.amazonaws.com"
    end
  end

  test "wildcard rules don't add rules with a literal `*` label" do
    assert %{icann: icann_rules} =
             PublicSufx.RulesParser.parse_rules(["// ===BEGIN ICANN DOMAINS===", "*.ck"])

    assert icann_rules == %{wildcard: [["ck"]]}
  end

  defp roundtrip_through_punycoding(domain) do
    domain
    |> PublicSufx.RulesParser.punycode_domain()
    |> to_charlist()
    |> :idna.decode(uts46: true)
    |> to_string()
  end
end
