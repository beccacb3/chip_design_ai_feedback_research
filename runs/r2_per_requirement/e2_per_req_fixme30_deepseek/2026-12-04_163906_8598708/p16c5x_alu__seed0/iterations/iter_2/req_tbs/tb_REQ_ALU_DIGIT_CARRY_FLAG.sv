module tb_REQ_ALU_DIGIT_CARRY_FLAG;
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
    task apply_reset;
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(posedge Clk);
            @(negedge Clk);
            Rst = 0;
            @(posedge Clk);
            @(negedge Clk);
        end
    endtask
    
    // Task to apply one clock cycle with given inputs
    task apply_cycle;
        input rst_val;
        input ce_val;
        input we_psw_val;
        input [11:0] alu_op_val;
        input [7:0] di_val;
        input [7:0] ki_val;
        input expected_dc;
        input [255:0] scenario;
        
        reg expected_dc_reg;
        reg [255:0] scenario_reg;
        
        begin
            expected_dc_reg = expected_dc;
            scenario_reg = scenario;
            
            // Set inputs away from clock edge
            @(negedge Clk);
            Rst = rst_val;
            CE = ce_val;
            WE_PSW = we_psw_val;
            ALU_Op = alu_op_val;
            DI = di_val;
            KI = ki_val;
            
            // Wait for rising edge and settle
            @(posedge Clk);
            #1;
            
            // Check DC
            if (DC !== expected_dc_reg) begin
                $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] %0s: DC = %b, expected %b", scenario_reg, DC, expected_dc_reg);
            end
            
            // Wait for negedge to complete cycle
            @(negedge Clk);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Scenario: reset_active
        apply_reset();
        if (DC !== 0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] reset_active: DC = %b, expected 0", DC);
        end
        
        // Scenario: digit_carry_selected
        // Set up addition that produces C3=1 (lower nibble carry)
        // A=0x0F, B=0x01 => lower nibble: 0xF+0x1=0x10, C3=1
        // DC_Sel = ALU_Op[5] & ALU_Op[4] = 1
        // Use ALU_Op = 12'h030 (bits 4,5 set for DC_Sel, addition operation)
        // First set W to 0x01 using a move operation
        // Use ALU_Op = 12'h001 (move KI to W)
        apply_cycle(0, 1, 0, 12'h001, 8'h00, 8'h01, 0, "setup_W"); // Move KI to W
        
        // Verify W was set correctly
        if (W !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] setup_W: W = %h, expected 01", W);
        end
        
        // Now test digit carry with C3=1
        // DI=0x0F, W=0x01, addition => 0x10, C3=1
        // DC_Sel=1, so DC should become C3=1
        apply_cycle(0, 1, 0, 12'h030, 8'h0F, 8'h00, 1, "digit_carry_selected_C3_1");
        
        // Test digit carry with C3=0
        // DI=0x0E, W=0x01, addition => 0x0F, C3=0
        apply_cycle(0, 1, 0, 12'h030, 8'h0E, 8'h00, 0, "digit_carry_selected_C3_0");
        
        // Scenario: psw_write_enabled
        // DC_Sel=0, WE_PSW=1, DC should become DO[1]
        // Set up operation where DO[1]=1
        // Use ALU_Op with DC_Sel=0 (bit5=0 or bit4=0), WE_PSW=1
        // ALU_Op = 12'h010 (bit4=1, bit5=0 => DC_Sel=0)
        // Set DI=0x02 so DO[1]=1 (assuming DO=DI for this op)
        apply_cycle(0, 1, 1, 12'h010, 8'h02, 8'h00, 1, "psw_write_enabled_DO1_1");
        
        // Test DO[1]=0
        apply_cycle(0, 1, 1, 12'h010, 8'h00, 8'h00, 0, "psw_write_enabled_DO1_0");
        
        // Scenario: psw_write_disabled
        // DC_Sel=0, WE_PSW=0, DC should retain value
        // First set DC to known value (1) via psw_write_enabled
        apply_cycle(0, 1, 1, 12'h010, 8'h02, 8'h00, 1, "setup_DC_1");
        // Now with WE_PSW=0, DC should stay 1
        apply_cycle(0, 1, 0, 12'h010, 8'h00, 8'h00, 1, "psw_write_disabled_retain_1");
        
        // Test retain 0
        apply_cycle(0, 1, 1, 12'h010, 8'h00, 8'h00, 0, "setup_DC_0");
        apply_cycle(0, 1, 0, 12'h010, 8'h02, 8'h00, 0, "psw_write_disabled_retain_0");
        
        // Scenario: clock_disabled
        // CE=0, DC should retain value
        // Set DC to 1 first
        apply_cycle(0, 1, 1, 12'h010, 8'h02, 8'h00, 1, "setup_DC_1_ce");
        // Now with CE=0, DC should stay 1 even with DC_Sel=1
        apply_cycle(0, 0, 0, 12'h030, 8'h0F, 8'h00, 1, "clock_disabled_retain_1");
        
        // Test retain 0 with CE=0
        apply_cycle(0, 1, 1, 12'h010, 8'h00, 8'h00, 0, "setup_DC_0_ce");
        apply_cycle(0, 0, 0, 12'h030, 8'h0F, 8'h00, 0, "clock_disabled_retain_0");
        
        // Additional edge case: reset during operation
        apply_cycle(1, 1, 1, 12'h030, 8'h0F, 8'h00, 0, "reset_during_op");
        
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end
    
endmodule
