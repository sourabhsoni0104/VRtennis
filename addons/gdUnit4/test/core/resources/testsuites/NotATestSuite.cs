namespace GdUnit4.Tests.Resources
{
	using static Assertions;
	
	
	public partial class NotATestSuite
	{
		[TestCase]
		public void TestFoo()
		{
			AssertBool(true).IsEqual(false);
		}
	}
}
