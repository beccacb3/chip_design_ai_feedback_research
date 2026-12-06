`timescale 1ns/1ps

module tb_REQ_ALU_DIGIT_CARRY_FLAG;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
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
    
    // Testbench control
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Test 1: Reset active
        @(negedge Clk);
        Rst = 1;
        @(posedge Clk);
        #1;
        if (DC !== 0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset did not clear DC");
        Rst = 0;
        
        // Test 2: Digit carry selected (DC_Sel = ALU_Op[5] & ALU_Op[4])
        // Setup: CE=1, DC_Sel=1, WE_PSW=0
        // Need to set C3 via addition operation
        // Use ALU_Op to select addition with carry-in
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        // Set ALU_Op[5:4] = 2'b11 for DC_Sel
        // Use addition operation (e.g., ALU_Op[3:0] = 4'b0001 for ADD)
        ALU_Op = 12'b0000_0011_0001; // DC_Sel=1, ADD operation
        DI = 8'h0F; // Lower nibble = 0xF
        KI = 8'h01; // Add 1 to lower nibble -> carry from bit 3
        @(posedge Clk);
        #1;
        // Expected DC = C3 = 1 (0xF + 1 = 0x10, carry from bit 3)
        if (DC !== 1) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel case: DC not set to C3");
        
        // Test 3: PSW write enabled (DC_Sel=0, WE_PSW=1)
        // DC should be set to DO[1]
        @(negedge Clk);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0000_0010; // DC_Sel=0, operation that sets DO[1]
        DI = 8'h02; // DO[1] = 1
        KI = 8'h00;
        @(posedge Clk);
        #1;
        if (DC !== 1) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW case: DC not set to DO[1]");
        
        // Test 4: PSW write disabled (DC_Sel=0, WE_PSW=0)
        // DC should retain its value
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'b0000_0000_0010; // DC_Sel=0
        DI = 8'h00; // DO[1] = 0, but should not affect DC
        KI = 8'h00;
        @(posedge Clk);
        #1;
        if (DC !== 1) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW disabled: DC changed");
        
        // Test 5: Clock disabled (CE=0)
        // DC should retain its value
        @(negedge Clk);
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0011_0001; // DC_Sel=1
        DI = 8'h0F;
        KI = 8'h01;
        @(posedge Clk);
        #1;
        if (DC !== 1) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] CE=0: DC changed");
        
        // Additional check: DC_Sel=0, WE_PSW=1, DO[1]=0
        @(negedge Clk);
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'b0000_0000_0010;
        DI = 8'h00; // DO[1] = 0
        KI = 8'h00;
        @(posedge Clk);
        #1;
        if (DC !== 0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW case: DC not cleared when DO[1]=0");
        
        // Test: DC_Sel=1, C3=0
        @(negedge Clk);
        CE = 1;
        WE_PSW = 0;
        ALU_Op = 12'b0000_0011_0001;
        DI = 8'h01; // Lower nibble = 1
        KI = 8'h01; // 1+1 = 2, no carry
        @(posedge Clk);
        #1;
        if (DC !== 0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel case: DC not cleared when C3=0");
        
        // Test: Reset clears DC even when CE=1
        @(negedge Clk);
        Rst = 1;
        CE = 1;
        @(posedge Clk);
        #1;
        if (DC !== 0) $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset with CE=1 did not clear DC");
        Rst = 0;
        
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end
    
    // Monitor for unexpected changes
    always @(posedge Clk) begin
        if (!Rst && CE) begin
            // Additional checks can be added here if needed
        end
    end
    
endmodule
