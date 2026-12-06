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
        if (W !== 8'b0) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset");

        // Test case: Write enabled
        CE = 1;
        ALU_Op = 12'b000000000001; // Example operation
        DI = 8'hAA; // Example data input
        WE_PSW = 1; // Enable write to W
        @(posedge Clk); // Wait for clock edge
        
        // Check DO after the clock edge
        if (DO !== DI) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO does not match expected input");

        // Check W register is updated
        @(posedge Clk); // Wait for next clock edge
        if (W !== DO) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated when WE_W is set");

        // Update expected value for W
        @(posedge Clk); // Wait for next clock edge
        if (W !== 8'hAA) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated correctly after write");

        // Test case: Write disabled
        WE_PSW = 0; // Disable write to W
        DI = 8'h55; // Change input data
        @(posedge Clk); // Wait for clock edge
        
        // Check DO after the clock edge
        if (DO !== 8'hAA) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO does not match expected input after write disabled");

        // Check W register retains its value
        @(posedge Clk); // Wait for next clock edge
        if (W !== 8'hAA) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when WE_W is not set");

        // Test case: Clock disabled
        CE = 0; // Disable clock enable
        ALU_Op = 12'b000000000010; // Another operation
        WE_PSW = 1; // Enable write to W
        @(posedge Clk); // Wait for clock edge
        
        // Check W register retains its value
        @(posedge Clk); // Wait for next clock edge
        if (W !== 8'hAA) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when CE is low");

        // End of tests
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        $finish;
    end

endmodule
