module tb_REQ_ALU_W_REGISTER_UPDATE;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT signals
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
        // Test reset behavior
        Rst = 1; CE = 0; WE_PSW = 0; ALU_Op = 12'b0; DI = 8'b0; KI = 8'b0;
        #(CLK_PERIOD);
        Rst = 0; // Release reset
        #(CLK_PERIOD);
        
        // Check W register after reset
        if (W !== 8'b0) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not cleared on reset");

        // Test write enabled scenario
        CE = 1; WE_PSW = 1; ALU_Op = 12'b000000000001; DI = 8'hAA; // Example operation
        #(CLK_PERIOD); // Wait for clock edge
        // Ensure DO is valid before checking W
        if (DO !== 8'hAA) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] DO not as expected before W update");
        if (W !== DO) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register not updated when WE_W is set");

        // Test write disabled scenario
        CE = 1; WE_PSW = 0; ALU_Op = 12'b000000000010; DI = 8'hBB; // Another operation
        #(CLK_PERIOD); // Wait for clock edge
        if (W !== 8'hAA) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when WE_W is not set");

        // Test clock disabled scenario
        CE = 0; WE_PSW = 1; ALU_Op = 12'b000000000011; DI = 8'hCC; // Another operation
        #(CLK_PERIOD); // Wait for clock edge
        if (W !== 8'hAA) 
            $fatal(1, "FAIL: [REQ_ALU_W_REGISTER_UPDATE] W register updated when CE is low");

        // Final checks
        $display("PASS: [REQ_ALU_W_REGISTER_UPDATE]");
        $finish;
    end

endmodule
