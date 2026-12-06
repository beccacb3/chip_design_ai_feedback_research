module tb_REQ_BIT_COUNTING;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    wire FRE;
    wire FWE;
    wire [7:0] RD;
    wire SS;
    wire SCK;
    wire MOSI;
    reg MISO;

    // DUT Instance
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );

    // Clock Generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test Procedure
    initial begin
        // Initialize signals
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 1'b0;

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test Case 1: Bit Counter Reset
        test_bit_counter_reset();

        // Test Case 2: Bit Counter Decrement
        test_bit_counter_decrement();

        // Test Case 3: Terminal Count Reached
        test_terminal_count_reached();

        // If all tests pass
        $display("PASS: [REQ_BIT_COUNTING]");
        $finish;
    end

    // Task to test bit counter reset
    task test_bit_counter_reset();
        // Prepare for a new transfer
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV

        // Assert load signal
        @(posedge Clk);
        // Wait for the load signal to be processed
        @(posedge Clk);
        if (dut.BitCnt !== 7) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter did not reset to 7 on new transfer.");
        end
    endtask

    // Task to test bit counter decrement
    task test_bit_counter_decrement();
        // Prepare for a new transfer
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV

        // Assert load signal
        @(posedge Clk);
        // Wait for clock cycles to decrement
        integer expected_count = 7;
        repeat (8) begin
            @(posedge Clk);
            // Check the counter value after each decrement
            if (dut.BitCnt !== expected_count) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Bit counter did not decrement correctly.");
            end
            expected_count--;
        end
    endtask

    // Task to test terminal count reached
    task test_terminal_count_reached();
        // Prepare for a new transfer
        TD = 9'b101010101; // Example data
        DAV = 1; // Indicate data is available
        #(CLK_PERIOD) DAV = 0; // Clear DAV

        // Assert load signal
        @(posedge Clk);
        // Wait for clock cycles to reach terminal count
        repeat (8) @(posedge Clk);
        
        if (!dut.TC_BitCnt) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Terminal count was not reached.");
        end
    endtask

endmodule
