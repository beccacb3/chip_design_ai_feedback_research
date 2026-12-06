`timescale 1ns/1ps

module tb_REQ_STATUS_FLAGS;
    // DUT interface signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [19:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [11:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // Testbench control
    integer test_count = 0;
    
    // Instruction memory model
    logic [15:0] imem [0:255];
    logic [15:0] current_instruction;
    
    // Data memory model (file registers)
    logic [7:0] dmem [0:4095];
    
    // Expected status flags
    logic exp_N, exp_OV, exp_Z, exp_DC, exp_C;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(20),
        .DSIZ(12),
        .WSIZ(16)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i = imem[iwb_adr_o[7:0]];
            iwb_ack_i = 1;
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                dmem[dwb_adr_o] = dwb_dat_o;
            end else begin
                dwb_dat_i = dmem[dwb_adr_o];
            end
            dwb_ack_i = 1;
        end else begin
            dwb_ack_i = 0;
        end
    end
    
    // Task to initialize memory
    task init_memory();
        integer i;
        for (i = 0; i < 256; i++) imem[i] = 16'h0000;
        for (i = 0; i < 4096; i++) dmem[i] = 8'h00;
        // Initialize special registers
        dmem[16'hD8] = 8'h00; // STATUS
        dmem[16'hE8] = 8'h00; // WREG
        dmem[16'hE0] = 8'h00; // BSR
        dmem[16'hD9] = 8'h00; // FSR2L
        dmem[16'hDA] = 8'h00; // FSR2H
        dmem[16'hE1] = 8'h00; // FSR1L
        dmem[16'hE2] = 8'h00; // FSR1H
        dmem[16'hE9] = 8'h00; // FSR0L
        dmem[16'hEA] = 8'h00; // FSR0H
        dmem[16'hF9] = 8'h00; // PCL
        dmem[16'hFA] = 8'h00; // PCLATH
        dmem[16'hFB] = 8'h00; // PCLATU
        dmem[16'hFC] = 8'h00; // STKPTR
        dmem[16'hFD] = 8'h00; // TOSL
        dmem[16'hFE] = 8'h00; // TOSH
        dmem[16'hFF] = 8'h00; // TOSU
    endtask
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        repeat (2) @(posedge clk_i);
        rst_i = 0;
        repeat (2) @(posedge clk_i);
    endtask
    
    // Task to load instruction and execute
    task execute_instruction(input [15:0] instr);
        imem[0] = instr;
        // Reset PC to 0
        dmem[16'hF9] = 8'h00;
        dmem[16'hFA] = 8'h00;
        dmem[16'hFB] = 8'h00;
        // Execute for enough cycles
        repeat (10) @(posedge clk_i);
    endtask
    
    // Task to check status flags
    task check_status_flags(input string test_name);
        logic [7:0] status;
        status = dmem[16'hD8];
        if (status[7] !== exp_N) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: N flag mismatch. Expected %0d, got %0d", test_name, exp_N, status[7]);
        end
        if (status[6] !== exp_OV) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: OV flag mismatch. Expected %0d, got %0d", test_name, exp_OV, status[6]);
        end
        if (status[2] !== exp_Z) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: Z flag mismatch. Expected %0d, got %0d", test_name, exp_Z, status[2]);
        end
        if (status[1] !== exp_DC) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: DC flag mismatch. Expected %0d, got %0d", test_name, exp_DC, status[1]);
        end
        if (status[0] !== exp_C) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: C flag mismatch. Expected %0d, got %0d", test_name, exp_C, status[0]);
        end
        test_count++;
    endtask
    
    // Task to set expected flags
    task set_expected_flags(input logic n, ov, z, dc, c);
        exp_N = n;
        exp_OV = ov;
        exp_Z = z;
        exp_DC = dc;
        exp_C = c;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        init_memory();
        reset_dut();
        
        // Test status_all: ADD instruction updates all flags
        // ADDWF 0x10, W (opcode: 0x3E10) - add file 0x10 to WREG
        dmem[16'h10] = 8'h05;
        dmem[16'hE8] = 8'h03; // WREG = 3
        set_expected_flags(0, 0, 0, 0, 0); // 3+5=8, no flags set
        execute_instruction(16'h3E10);
        check_status_flags("status_all_add");
        
        // Test status_czn: SUB instruction updates C, Z, N
        // SUBWF 0x10, W (opcode: 0x3C10) - subtract file from WREG
        dmem[16'h10] = 8'h05;
        dmem[16'hE8] = 8'h03; // WREG = 3
        set_expected_flags(1, 0, 0, 0, 0); // 3-5 = -2, C=0 (borrow), N=1
        execute_instruction(16'h3C10);
        check_status_flags("status_czn_sub");
        
        // Test status_zn: XOR instruction updates Z, N only
        // XORWF 0x10, W (opcode: 0x3A10)
        dmem[16'h10] = 8'h03;
        dmem[16'hE8] = 8'h03; // WREG = 3
        set_expected_flags(0, 0, 1, 0, 0); // 3^3=0, Z=1
        execute_instruction(16'h3A10);
        check_status_flags("status_zn_xor");
        
        // Test status_z: MOVF instruction updates Z only
        // MOVF 0x10, W (opcode: 0x3810)
        dmem[16'h10] = 8'h00;
        set_expected_flags(0, 0, 1, 0, 0); // value 0, Z=1
        execute_instruction(16'h3810);
        check_status_flags("status_z_movf");
        
        // Test status_c: RLC instruction updates C only
        // RLCF 0x10, W (opcode: 0x3610)
        dmem[16'h10] = 8'h80;
        set_expected_flags(0, 0, 0, 0, 1); // rotate left, MSB goes to C
        execute_instruction(16'h3610);
        check_status_flags("status_c_rlc");
        
        // Test status_write: Direct STATUS register write
        // MOVLW 0x85, then MOVWF STATUS
        // MOVLW 0x85 (opcode: 0x0C85)
        set_expected_flags(1, 0, 1, 0, 1); // 0x85 = 1000_0101
        execute_instruction(16'h0C85);
        // MOVWF STATUS (opcode: 0x00D8)
        execute_instruction(16'h00D8);
        check_status_flags("status_write");
        
        // Test status_restore: Return from interrupt restores status
        // Setup: Save status to stack, modify, then return
        // For simplicity, test that RETFIE restores status
        // Set up stack with saved status
        dmem[16'hFD] = 8'h85; // TOSL = 0x85 (saved status)
        dmem[16'hFE] = 8'h00;
        dmem[16'hFF] = 8'h00;
        dmem[16'hFC] = 8'h01; // STKPTR = 1
        set_expected_flags(1, 0, 1, 0, 1); // Restored status = 0x85
        execute_instruction(16'h0009); // RETFIE
        check_status_flags("status_restore");
        
        // Test all_flags_wn_0: Write N=0
        // MOVLW 0x7F, MOVWF STATUS (N=0)
        set_expected_flags(0, 0, 0, 0, 0);
        execute_instruction(16'h0C7F);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wn_0");
        
        // Test all_flags_wn_1: Write N=1
        // MOVLW 0x80, MOVWF STATUS (N=1)
        set_expected_flags(1, 0, 0, 0, 0);
        execute_instruction(16'h0C80);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wn_1");
        
        // Test all_flags_wov_0: Write OV=0
        // MOVLW 0xBF, MOVWF STATUS (OV=0)
        set_expected_flags(1, 0, 1, 1, 1);
        execute_instruction(16'h0CBF);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wov_0");
        
        // Test all_flags_wov_1: Write OV=1
        // MOVLW 0xC0, MOVWF STATUS (OV=1)
        set_expected_flags(1, 1, 0, 0, 0);
        execute_instruction(16'h0CC0);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wov_1");
        
        // Test all_flags_wz_0: Write Z=0
        // MOVLW 0xFB, MOVWF STATUS (Z=0)
        set_expected_flags(1, 1, 0, 1, 1);
        execute_instruction(16'h0CFB);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wz_0");
        
        // Test all_flags_wz_1: Write Z=1
        // MOVLW 0x04, MOVWF STATUS (Z=1)
        set_expected_flags(0, 0, 1, 0, 0);
        execute_instruction(16'h0C04);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wz_1");
        
        // Test all_flags_wdc_0: Write DC=0
        // MOVLW 0xFD, MOVWF STATUS (DC=0)
        set_expected_flags(1, 1, 1, 0, 1);
        execute_instruction(16'h0CFD);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wdc_0");
        
        // Test all_flags_wdc_1: Write DC=1
        // MOVLW 0x02, MOVWF STATUS (DC=1)
        set_expected_flags(0, 0, 0, 1, 0);
        execute_instruction(16'h0C02);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wdc_1");
        
        // Test all_flags_wc_0: Write C=0
        // MOVLW 0xFE, MOVWF STATUS (C=0)
        set_expected_flags(1, 1, 1, 1, 0);
        execute_instruction(16'h0CFE);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wc_0");
        
        // Test all_flags_wc_1: Write C=1
        // MOVLW 0x01, MOVWF STATUS (C=1)
        set_expected_flags(0, 0, 0, 0, 1);
        execute_instruction(16'h0C01);
        execute_instruction(16'h00D8);
        check_status_flags("all_flags_wc_1");
        
        // All tests passed
        $display("PASS: [REQ_STATUS_FLAGS]");
        $finish;
    end
    
endmodule
