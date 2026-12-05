`timescale 1ns/1ps

module tb_REQ_ALU_ZERO_FLAG;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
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
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset
    task apply_reset();
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to set DO and Z in a single clock cycle
    // ALU_Op[0]=1 selects DI as source for DO
    // Z_Sel = ALU_Op[5]
    // WE_PSW controls Z update when Z_Sel=0
    task set_do_and_z(input [7:0] do_value, input z_sel, input we_psw);
        begin
            ALU_Op = {7'h00, z_sel, 3'h0, 1'b1}; // ALU_Op[5]=z_sel, ALU_Op[0]=1
            DI = do_value;
            CE = 1;
            WE_PSW = we_psw;
            @(posedge Clk);
            #1;
            // Verify DO was set correctly
            if (DO !== do_value) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_do_and_z: Expected DO=%0h, got DO=%0h", do_value, DO);
            end
        end
    endtask
    
    // Task to check Z value
    task check_z(input expected_z, input string scenario);
        begin
            if (Z !== expected_z) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] %s: Expected Z=%0b, got Z=%0b", scenario, expected_z, Z);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Test 1: reset_active
        apply_reset();
        check_z(1'b0, "reset_active");
        $display("PASS: reset_active");
        
        // Test 2: zero_test_zero_result (Z_Sel=1, DO=0, WE_PSW=0)
        set_do_and_z(8'h00, 1'b1, 1'b0);
        check_z(1'b1, "zero_test_zero_result");
        $display("PASS: zero_test_zero_result");
        
        // Test 3: zero_test_nonzero_result (Z_Sel=1, DO!=0, WE_PSW=0)
        set_do_and_z(8'h01, 1'b1, 1'b0);
        check_z(1'b0, "zero_test_nonzero_result");
        $display("PASS: zero_test_nonzero_result");
        
        // Test 4: psw_write_enabled (WE_PSW=1, Z_Sel=0, DO[2]=1)
        set_do_and_z(8'h04, 1'b0, 1'b1);
        check_z(1'b1, "psw_write_enabled DO[2]=1");
        $display("PASS: psw_write_enabled DO[2]=1");
        
        // Test 5: psw_write_enabled (WE_PSW=1, Z_Sel=0, DO[2]=0)
        set_do_and_z(8'h00, 1'b0, 1'b1);
        check_z(1'b0, "psw_write_enabled DO[2]=0");
        $display("PASS: psw_write_enabled DO[2]=0");
        
        // Test 6: psw_write_disabled (WE_PSW=0, Z_Sel=0, Z retains)
        // First set Z to known value (Z=1 via WE_PSW with DO[2]=1)
        set_do_and_z(8'h04, 1'b0, 1'b1);
        check_z(1'b1, "setup Z=1 for retention test");
        // Now disable WE_PSW and change DO
        set_do_and_z(8'h00, 1'b0, 1'b0);
        check_z(1'b1, "psw_write_disabled retains Z=1");
        $display("PASS: psw_write_disabled retains Z=1");
        
        // Test 7: clock_disabled (CE=0, Z retains)
        // Set Z to known value (Z=0 via WE_PSW with DO[2]=0)
        set_do_and_z(8'h00, 1'b0, 1'b1);
        check_z(1'b0, "setup Z=0 for CE test");
        // Now disable CE
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'h001;
        DI = 8'h04; // Would set Z=1 if CE were high
        @(posedge Clk);
        #1;
        check_z(1'b0, "clock_disabled retains Z=0");
        $display("PASS: clock_disabled retains Z=0");
        
        // Test 8: Z_Sel takes priority over WE_PSW
        // Set Z_Sel=1, WE_PSW=1, DO=0 -> Z should be 1 (from Z_Tst)
        set_do_and_z(8'h00, 1'b1, 1'b1);
        check_z(1'b1, "Z_Sel priority over WE_PSW");
        $display("PASS: Z_Sel priority over WE_PSW");
        
        // Test 9: Z_Sel takes priority over WE_PSW with nonzero DO
        // Set Z_Sel=1, WE_PSW=1, DO=1 -> Z should be 0 (from Z_Tst)
        set_do_and_z(8'h01, 1'b1, 1'b1);
        check_z(1'b0, "Z_Sel priority over WE_PSW nonzero");
        $display("PASS: Z_Sel priority over WE_PSW nonzero");
        
        // Test 10: Reset clears Z even when CE=1
        Rst = 1;
        CE = 1;
        WE_PSW = 1;
        ALU_Op = 12'h021;
        DI = 8'h00;
        @(posedge Clk);
        #1;
        check_z(1'b0, "reset clears Z");
        $display("PASS: reset clears Z");
        Rst = 0;
        
        // All tests passed
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Testbench timeout");
    end

endmodule
