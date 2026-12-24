int RunAnsiSequenceParserTests();
int RunOscHyperlinkTests();
int RunTerminalCellModelTests();
int RunEncodedTextDecoderTests();
int RunImagePreviewTests();

int main()
{
    const int failures = RunAnsiSequenceParserTests() | RunOscHyperlinkTests()
        | RunTerminalCellModelTests() | RunEncodedTextDecoderTests()
        | RunImagePreviewTests();
    return failures ? 1 : 0;
}
