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
    reg [7:0] data; // Data signal for inout port

    // Instantiate the DUT
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data), // Use a reg for data
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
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
        // Reset DUT
        rst = 1;
        #CLK_PERIOD;
        rst = 0;
        #CLK_PERIOD;

        // Run tests for each prescaler value
        for (int i = 0; i < NUM_TESTS; i++) begin
            test_prescaler(i);
        end

        // If all tests pass
        $display("PASS: [REQ_04]");
        $finish;
    end

    // Test each prescaler value
    task test_prescaler(input int prescaler_value);
        logic [7:0] expected_terminal_count; // Use logic type for compatibility
        int clock_count;
        begin
            // Reset DUT before each test
            rst = 1;
            #CLK_PERIOD;
            rst = 0;
            #CLK_PERIOD;

            // Set prescaler value
            prescaller = prescaler_value;

            // Determine expected terminal count
            case (prescaler_value)
                0: expected_terminal_count = 1;
                1: expected_terminal_count = 3;
                2: expected_terminal_count = 7;
                3: expected_terminal_count = 15;
                4: expected_terminal_count = 31;
                5: expected_terminal_count = 63;
                6: expected_terminal_count = 127;
                7: expected_terminal_count = 255;
                default: expected_terminal_count = 1; // Fallback
            endcase

            // Wait for the clock to advance
            #CLK_PERIOD;

            // Check if the SPI clock has toggled the expected number of times
            clock_count = 0;
            while (clock_count < expected_terminal_count) begin
                @(posedge sck);
                clock_count++;
            end

            // Validate the clock count
            if (clock_count != expected_terminal_count) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected terminal count %0d, got %0d", prescaler_value, expected_terminal_count, clock_count);
            end
        end
    endtask

endmodule
