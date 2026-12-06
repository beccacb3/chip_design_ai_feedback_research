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

    // Test procedure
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
        #(CLK_PERIOD); // Hold reset for one clock cycle
        Rst = 0;
        #(3 * CLK_PERIOD); // Wait for additional clock cycles for stabilization

        // Check initial state after reset
        check_initial_state();

        // End simulation
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

    // Task to check initial state
    task check_initial_state;
        // Local variables for expected values
        reg expected_FRE;
        reg expected_FWE;
        reg expected_SS;
        reg expected_SCK;
        reg [7:0] expected_RD;

        // Expected values
        expected_FRE = 0;
        expected_FWE = 0;
        expected_SS = 1; // SS should be high after reset
        expected_SCK = 0; // SCK should be low after reset
        expected_RD = 8'b0; // RD should be zero after reset

        // Check FRE
        if (FRE !== expected_FRE) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE is not initialized to 0");

        // Check FWE
        if (FWE !== expected_FWE) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE is not initialized to 0");

        // Check SS
        if (SS !== expected_SS) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] SS is not initialized to 1");

        // Check SCK
        if (SCK !== expected_SCK) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] SCK is not initialized to 0");

        // Check RD
        if (RD !== expected_RD) 
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD is not initialized to 0");
    endtask

endmodule
