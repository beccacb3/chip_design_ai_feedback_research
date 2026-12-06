module tb_REQ_RESET_INIT;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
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

    // Reset and check initialization
    initial begin
        // Initialize signals
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;

        // Apply reset
        Rst = 1;
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD); // Allow time for DUT to stabilize

        // Check internal states after reset
        check_initial_conditions();

        // End simulation
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

    // Task to check initial conditions
    task check_initial_conditions;
        // Check FRE
        if (FRE !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE should be 0 after reset");

        // Check FWE
        if (FWE !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE should be 0 after reset");

        // Check SS
        #(CLK_PERIOD); // Allow time for SS to stabilize
        if (SS !== 1'b1) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] SS should be 1 after reset");

        // Check SCK
        if (SCK !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] SCK should be 0 after reset");

        // Check MOSI
        if (MOSI !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI should be 0 after reset");

        // Check RD
        if (RD !== 8'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD should be 0 after reset");

        // Check LSB
        if (LSB !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] LSB should be 0 after reset");

        // Check Mode
        if (Mode !== 2'b00) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] Mode should be 00 after reset");

        // Check Rate
        if (Rate !== 3'b000) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] Rate should be 000 after reset");

        // Check DAV
        if (DAV !== 1'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] DAV should be 0 after reset");

        // Check TD
        if (TD !== 9'b0) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] TD should be 0 after reset");
    endtask

endmodule
