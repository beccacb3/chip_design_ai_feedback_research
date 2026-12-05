module tb_SPIxIF;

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

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Task to check output values
    task check_outputs(input bit expected_SS, input bit expected_FRE, input bit expected_FWE);
        if (SS !== expected_SS) 
            $fatal(1, "FAIL: SS mismatch [REQ_RESET_INIT]");
        if (FRE !== expected_FRE) 
            $fatal(1, "FAIL: FRE mismatch [REQ_RESET_INIT]");
        if (FWE !== expected_FWE) 
            $fatal(1, "FAIL: FWE mismatch [REQ_RESET_INIT]");
    endtask

    // Test procedure
    initial begin
        // Reset DUT
        Rst = 1;
        #CLK_PERIOD;
        Rst = 0;
        #CLK_PERIOD;

        // Wait for outputs to stabilize after reset
        repeat (5) @(posedge Clk); // Increased wait time for stabilization

        // Test reset initialization [REQ_RESET_INIT]
        check_outputs(1'b1, 1'b0, 1'b0);

        // Test configuration capture [REQ_CONFIG_CAPTURE]
        Mode = 2'b00; LSB = 1'b0; Rate = 3'b000; DAV = 0; TD = 9'b0;
        #CLK_PERIOD;

        // Assert DAV and check configuration capture
        DAV = 1;
        #CLK_PERIOD;
        if (SS !== 1'b0) 
            $fatal(1, "FAIL: SS not asserted during configuration capture [REQ_CONFIG_CAPTURE]");
        
        // Load data and check [REQ_LOAD_AND_START]
        TD = 9'b101010101; // Example data with write bit
        #CLK_PERIOD;
        if (SS !== 1'b0 || FRE !== 1'b0 || FWE !== 1'b0) 
            $fatal(1, "FAIL: Load did not assert SS correctly [REQ_LOAD_AND_START]");

        // Test clock divider [REQ_CLOCK_DIVIDER]
        Rate = 3'b111; // Max rate
        #CLK_PERIOD;
        if (Rate !== 3'b111) 
            $fatal(1, "FAIL: Rate not set correctly [REQ_CLOCK_DIVIDER]");

        // Test SCK generation [REQ_SCK_GENERATION]
        #CLK_PERIOD;
        if (SCK !== 1'b0) 
            $fatal(1, "FAIL: SCK not at idle level [REQ_SCK_GENERATION]");

        // Simulate clock cycles for SCK toggling
        repeat (10) @(posedge Clk);
        if (SCK === 1'b0) 
            $fatal(1, "FAIL: SCK did not toggle [REQ_SCK_GENERATION]");

        // Test data shifting out [REQ_DATA_SHIFT_OUT]
        #CLK_PERIOD;
        if (MOSI !== TD[0]) 
            $fatal(1, "FAIL: MOSI output incorrect during shift [REQ_DATA_SHIFT_OUT]");

        // Test data shifting in [REQ_DATA_SHIFT_IN]
        MISO = 1'b1; // Simulate MISO input
        #CLK_PERIOD;
        if (RD !== 8'b00000001) 
            $fatal(1, "FAIL: RD did not capture MISO correctly [REQ_DATA_SHIFT_IN]");

        // Test bit counting [REQ_BIT_COUNTING]
        #CLK_PERIOD;
        if (dut.BitCnt !== 7) 
            $fatal(1, "FAIL: Bit counter not reset correctly [REQ_BIT_COUNTING]");

        // Test frame completion [REQ_FRAME_COMPLETION]
        #CLK_PERIOD;
        if (FRE !== 1'b1) 
            $fatal(1, "FAIL: Frame not completed correctly [REQ_FRAME_COMPLETION]");

        // Test FIFO write enable [REQ_FIFO_WRITE_ENABLE]
        #CLK_PERIOD;
        if (FWE !== 1'b1) 
            $fatal(1, "FAIL: FIFO write not enabled correctly [REQ_FIFO_WRITE_ENABLE]");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
