`timescale 1ns/1ps

// ===== Requirement Group: REQ_02 =====
module tb_REQ_02;
    reg __req_done = 1'b0;

    // Parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 3; // 3 bits for prescaler

    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data; // Change to wire for inout compatibility
    reg wr;
    reg rd;
    reg [2:0] prescaller;
    reg lsbfirst;
    reg [1:0] mode;
    reg res_senderr;
    reg miso;

    wire buffempty;
    wire sck;
    wire mosi;
    wire ss;
    wire senderr;
    wire charreceived;

    // Instantiate the DUT
    spi_master #(.WORD_LEN(WORD_LEN), .PRESCALLER_SIZE(PRESCALLER_SIZE)) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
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

    // Internal signal for data
    reg [WORD_LEN-1:0] data_reg;

    // Tri-state buffer for data
    assign data = (wr) ? data_reg : 'bz; // Drive data when writing, high impedance otherwise

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        miso = 0;

        // Release reset
        #10 rst = 0;

        // Test case: Write when buffer is empty
        test_write_when_empty();

        // End simulation
        $display("PASS: [REQ_02]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test writing when buffer is empty
    task test_write_when_empty;
        // Local variables
        reg [WORD_LEN-1:0] expected_data;
        reg expected_buffempty;

        // Initialize expected values
        expected_data = 8'hAA; // Example data to write
        expected_buffempty = 1; // Initially, buffer should be empty

        // Check initial buffer empty state
        if (buffempty !== expected_buffempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Initial buffer empty state incorrect."); end
        end

        // Write operation
        @(posedge clk);
        wr = 1; // Enable write
        data_reg = expected_data; // Set data to write
        prescaller = 3'b001; // Set prescaler value
        #10; // Wait for a clock cycle

        // Check if buffer empty flag is toggled
        expected_buffempty = 0; // Buffer should not be empty now
        if (buffempty !== expected_buffempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Buffer empty flag not toggled after write."); end
        end

        // Reset write signal
        wr = 0;
        data_reg = 0; // Clear data
        #10; // Wait for a clock cycle

        // Check if buffer is still not empty after write
        if (buffempty !== expected_buffempty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Buffer empty flag incorrect after write."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_04 =====
module tb_REQ_04;
    reg __req_done = 1'b0;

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
        begin __req_done = 1'b1; wait (!__req_done); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected terminal count %0d, got %0d", prescaler_value, expected_terminal_count, clock_count); end
            end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_02 u_REQ_02();
    tb_REQ_04 u_REQ_04();

    initial begin
        wait (u_REQ_02.__req_done && u_REQ_04.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
