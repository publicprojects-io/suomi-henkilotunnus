// The README's code examples, run as tests so that the README cannot drift from the code.
// Generated from the same snippets as the README.
using System.Linq;
using Xunit;

namespace PublicProjects.Tests;

public class SuomiHenkilotunnusReadmeTests
{
    /// <summary>README: 1. Validate what the user typed</summary>
    [Fact]
    public void Tutorial1()
    {
        var typed = "131052-308T";
        if (SuomiHenkilotunnus.Validate(typed) is null)
        {
            // Accept the value.
        }
        Assert.True(SuomiHenkilotunnus.IsValid(typed));
    }

    /// <summary>README: 2. Tell the user what is wrong</summary>
    [Fact]
    public void Tutorial2()
    {
        static string Message(SuomiHenkilotunnusError error) => error switch
        {
                SuomiHenkilotunnusError.Characters => "This number contains characters that are not allowed.",
                SuomiHenkilotunnusError.Length => "This number has the wrong number of characters.",
                SuomiHenkilotunnusError.Checksum => "This number looks mistyped: its check digit does not match.",
                SuomiHenkilotunnusError.Date => "The date of birth in this number is not a real date.",
                SuomiHenkilotunnusError.Structure => "This number does not follow the issuing rules.",
            _ => "This number is not valid.",
        };

        var error = SuomiHenkilotunnus.Validate("\u00a731052-308T");
        Assert.Equal("This number contains characters that are not allowed.", error is { } e ? Message(e) : "");
    }

    /// <summary>README: 3. Keep the validated value</summary>
    [Fact]
    public void Tutorial3()
    {
        static string Record(SuomiHenkilotunnus id) => $"stored {id.Value.Length} characters";

        var id = SuomiHenkilotunnus.Parse("131052-308T");
        Assert.Equal("131052-308T", id.Value);
        Assert.Equal("stored 11 characters", Record(id));
    }

    /// <summary>README: 4. Normalize before storing</summary>
    [Fact]
    public void Tutorial4()
    {
        Assert.Equal("131052-308T", SuomiHenkilotunnus.Compact("131052-308T"));
    }

    /// <summary>README: 5. Check many values at once</summary>
    [Fact]
    public void Tutorial5()
    {
        string[] inputs = ["131052-308T", "\u00a731052-308T", ""];
        var accepted = inputs.Where(SuomiHenkilotunnus.IsValid).ToArray();
        Assert.Equal(new[] { "131052-308T" }, accepted);

        var problems = inputs.Select(SuomiHenkilotunnus.Validate).Where(error => error is not null).ToArray();
        Assert.Equal(2, problems.Length);
    }

    /// <summary>README: 6. Catch an invalid value</summary>
    [Fact]
    public void Tutorial6()
    {
        var thrown = Assert.Throws<SuomiHenkilotunnusException>(() => SuomiHenkilotunnus.Parse("\u00a731052-308T"));
        Assert.Equal(SuomiHenkilotunnusError.Characters, thrown.Error);
        Assert.False(SuomiHenkilotunnus.TryParse("\u00a731052-308T", out _));
    }
}
