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
    
    // Testbench control
    integer errors = 0;
    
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
    
    // Task to set DO to a specific value using a known operation
    // We use ALU_Op[0]=1 to select DI as the source for DO (based on spec)
    // This is a documented operation that passes DI to DO
    task set_do_value(input [7:0] do_value);
        begin
            ALU_Op = 12'h001; // Op that makes DO = DI
            DI = do_value;
            CE = 1;
            WE_PSW = 0;
            @(posedge Clk);
            #1;
            // Verify DO was set correctly
            if (DO !== do_value) begin
                $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] set_do_value: Expected DO=%0h, got DO=%0h", do_value, DO);
            end
        end
    endtask
    
    // Task to set Z via Z_Sel (ALU_Op[5]=1) with specific DO value
    task set_z_via_zsel(input [7:0] do_value);
        begin
            // First set DO to the desired value
            set_do_value(do_value);
            // Now set Z_Sel=1 to update Z from Z_Tst
            ALU_Op = 12'h021; // Z_Sel=1, op that makes DO=DI
            DI = do_value;
            CE = 1;
            WE_PSW = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to set Z via WE_PSW (Z = DO[2])
    task set_z_via_psw(input [7:0] do_value);
        begin
            // First set DO to the desired value
            set_do_value(do_value);
            // Now set WE_PSW=1, Z_Sel=0 to update Z from DO[2]
            ALU_Op = 12'h001; // Z_Sel=0, op that makes DO=DI
            DI = do_value;
            CE = 1;
            WE_PSW = 1;
            @(posedge Clk);
            #1;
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
        
        // Test 2: zero_test_zero_result (Z_Sel=1, DO=0)
        set_z_via_zsel(8'h00);
        check_z(1'b1, "zero_test_zero_result");
        $display("PASS: zero_test_zero_result");
        
        // Test 3: zero_test_nonzero_result (Z_Sel=1, DO!=0)
        set_z_via_zsel(8'h01);
        check_z(1'b0, "zero_test_nonzero_result");
        $display("PASS: zero_test_nonzero_result");
        
        // Test 4: psw_write_enabled (WE_PSW=1, Z_Sel=0, DO[2]=1)
        set_z_via_psw(8'h04); // DO[2]=1
        check_z(1'b1, "psw_write_enabled DO[2]=1");
        $display("PASS: psw_write_enabled DO[2]=1");
        
        // Test 5: psw_write_enabled (WE_PSW=1, Z_Sel=0, DO[2]=0)
        set_z_via_psw(8'h00); // DO[2]=0
        check_z(1'b0, "psw_write_enabled DO[2]=0");
        $display("PASS: psw_write_enabled DO[2]=0");
        
        // Test 6: psw_write_disabled (WE_PSW=0, Z_Sel=0, Z retains)
        // First set Z to known value
        set_z_via_psw(8'h04); // Z=1
        // Now disable WE_PSW and change DO
        set_do_value(8'h00); // DO=0
        ALU_Op = 12'h001; // Z_Sel=0
        DI = 8'h00;
        CE = 1;
        WE_PSW = 0;
        @(posedge Clk);
        #1;
        check_z(1'b1, "psw_write_disabled retains Z=1");
        $display("PASS: psw_write_disabled retains Z=1");
        
        // Test 7: clock_disabled (CE=0, Z retains)
        // Set Z to known value
        set_z_via_psw(8'h00); // Z=0
        // Now disable CE
        CE = 0;
        WE_PSW = 1;
        ALU_Op = 12'h001;
        DI = 8'h04; // Would set Z=1 if CE were high
        @(posedge Clk);
        #1;
        check_z(1'b0, "clock_disabled retains Z=0");
        $display("PASS: clock_disabled retains Z=0");
        
        // Test 8: Additional check - Z_Sel takes priority over WE_PSW
        // Set Z_Sel=1, WE_PSW=1, DO=0 -> Z should be 1 (from Z_Tst)
        set_do_value(8'h00); // Ensure DO=0
        ALU_Op = 12'h021; // Z_Sel=1
        DI = 8'h00;
        CE = 1;
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        check_z(1'b1, "Z_Sel priority over WE_PSW");
        $display("PASS: Z_Sel priority over WE_PSW");
        
        // Test 9: Reset clears Z even when CE=1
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
