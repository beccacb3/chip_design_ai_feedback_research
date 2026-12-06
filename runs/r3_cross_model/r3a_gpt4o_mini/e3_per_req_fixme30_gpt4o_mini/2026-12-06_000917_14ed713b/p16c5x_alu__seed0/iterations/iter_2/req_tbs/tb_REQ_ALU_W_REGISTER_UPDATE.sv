module tb_REQ_ALU_W_REGISTER_UPDATE;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Wait for a clock cycle
        @(posedge Clk);
        
        // Reset the DUT
        Rst = 1;
        @(posedge Clk);
        Rst = 0;

        // Check W register after reset
        @(posedge Clk);
        if (W !== 8'b0) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset");

        // Test case 1: Write enabled, CE high
        CE = 1;
        ALU_Op = 12'b000000000001; // Example operation that sets DO to 8'b00000001
        DI = 8'b00000001; // Input data
        WE_PSW = 1; // Enable write to W
        @(posedge Clk);
        
        // Check DO after operation
        if (DO !== 8'b00000001) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO not as expected after operation");

        // Check W register is updated
        @(posedge Clk); // Ensure DUT has processed the input
        if (W !== DO) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated when WE_W is high");

        // Test case 2: Write disabled, CE high
        WE_PSW = 0; // Disable write to W
        ALU_Op = 12'b000000000010; // Another operation
        DI = 8'b00000010; // New input data
        @(posedge Clk);
        
        // Check DO after operation
        if (DO !== 8'b00000010) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO not as expected after operation");

        // Check W register retains its value
        @(posedge Clk); // Ensure DUT has processed the input
        if (W !== 8'b00000001) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when WE_W is low");

        // Test case 3: CE low, W should not change
        CE = 0; // Disable clock enable
        ALU_Op = 12'b000000000011; // Another operation
        DI = 8'b00000011; // New input data
        @(posedge Clk);
        
        // Check DO after operation
        if (DO !== 8'b00000011) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO not as expected after operation");

        // Check W register retains its value
        @(posedge Clk); // Ensure DUT has processed the input
        if (W !== 8'b00000001) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register changed when CE is low");

        // Test case 4: Reset and check W
        Rst = 1;
        @(posedge Clk);
        Rst = 0;
        @(posedge Clk); // Wait for the reset to take effect
        if (W !== 8'b0) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset");

        // End of tests
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        $finish;
    end

endmodule
