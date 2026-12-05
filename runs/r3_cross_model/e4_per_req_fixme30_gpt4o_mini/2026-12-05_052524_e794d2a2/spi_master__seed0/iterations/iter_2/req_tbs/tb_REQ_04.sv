module tb_REQ_04;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam NUM_TESTS = 8; // Number of prescaler tests

    // DUT Signals
    reg clk;
    reg rst;
    reg [2:0] prescaller;
    wire buffempty;
    wire sck;
    wire mosi;
    reg miso;
    reg wr;
    reg rd;
    reg lsbfirst;
    reg [1:0] mode;
    wire senderr;
    reg res_senderr;
    wire charreceived;

    // Instantiate the DUT
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(8'b0), // Not used in this test
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(), // Slave select signal not used
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        lsbfirst = 0;
        mode = 2'b00; // Default SPI mode
        res_senderr = 0;
        miso = 0;

        // Release reset for a longer duration
        #(CLK_PERIOD * 2) rst = 0;

        // Run tests for each prescaler value
        for (int i = 0; i < NUM_TESTS; i++) begin
            prescaller = i;
            #(CLK_PERIOD * 2); // Wait for two clock cycles to allow DUT to process

            // Check the expected terminal count
            int expected_count = get_expected_terminal_count(i);
            if (expected_count != get_terminal_count()) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected terminal count %0d, got %0d", i, expected_count, get_terminal_count());
            end
        end

        // All tests passed
        $display("PASS: [REQ_04]");
        $finish;
    end

    // Function to get expected terminal count based on prescaler value
    function int get_expected_terminal_count(input int prescaler);
        case (prescaler)
            3'b000: get_expected_terminal_count = 1;
            3'b001: get_expected_terminal_count = 3;
            3'b010: get_expected_terminal_count = 7;
            3'b011: get_expected_terminal_count = 15;
            3'b100: get_expected_terminal_count = 31;
            3'b101: get_expected_terminal_count = 63;
            3'b110: get_expected_terminal_count = 127;
            3'b111: get_expected_terminal_count = 255;
            default: get_expected_terminal_count = 1; // Fallback
        endcase
    endfunction

    // Function to get the terminal count from the DUT
    function int get_terminal_count();
        // This function should return the current terminal count from the DUT.
        // Since the DUT does not expose this directly, we will simulate the expected behavior.
        // In a real scenario, this would involve reading a register or similar.
        // For now, we will return a placeholder value.
        return 1; // Placeholder, replace with actual DUT logic if available
    endfunction

endmodule
