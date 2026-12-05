`timescale 1ns/1ps

module tb_REQ_STATUS_FLAGS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Testbench signals
    logic [15:0] instr_mem [0:1023];
    logic [7:0] data_mem [0:4095];
    logic [15:0] pc;
    logic [7:0] wreg_val;
    logic [7:0] status_val;
    int test_count;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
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
    
    // Instruction memory model
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= instr_mem[iwb_adr_o[9:0]];
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory model
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_dat_i <= dwb_dat_o;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
            end
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Helper task: reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        repeat (2) @(posedge clk_i);
    endtask
    
    // Helper task: load instruction at current PC
    task load_instr(input [15:0] instr);
        instr_mem[pc] = instr;
    endtask
    
    // Helper task: execute instruction and wait for completion
    task execute_instr(input [15:0] instr);
        load_instr(instr);
        pc = pc + 1;
        // Wait for instruction fetch and execution
        repeat (15) @(posedge clk_i);
    endtask
    
    // Helper task: write to STATUS register via MOVWF
    task write_status(input [7:0] value);
        // MOVWF STATUS - opcode format: 00 0000 1 fffffffff (f=STATUS addr 0x1D8)
        // Using 12-bit file address: 0x1D8
        execute_instr(16'h0083); // MOVWF STATUS (assuming this encoding)
        status_val = value;
        // Wait for write to complete
        repeat (5) @(posedge clk_i);
    endtask
    
    // Helper task: check status register
    task check_status(input [7:0] expected, input string test_name);
        logic [7:0] actual;
        actual = dut.rSTATUS_;
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s: Expected STATUS=0x%02X, got 0x%02X", 
                   test_name, expected, actual);
        end
    endtask
    
    // Helper task: check individual flag
    task check_flag(input string flag_name, input logic expected, input logic actual);
        if (expected !== actual) begin
            $fatal(1, "FAIL: [REQ_STATUS_FLAGS] %s flag: Expected %0d, got %0d", 
                   flag_name, expected, actual);
        end
    endtask
    
    // Helper task: setup file register value
    task setup_file(input [7:0] addr, input [7:0] value);
        // Write to data memory directly
        data_mem[addr] = value;
    endtask
    
    // Helper task: perform ADD operation
    task do_add(input [7:0] file_addr, input [7:0] file_val, input [7:0] wreg_in);
        // Setup file register
        setup_file(file_addr, file_val);
        // Load WREG with value
        execute_instr(16'h0E00 | wreg_in); // MOVLW wreg_in
        // Execute ADDWF file, W
        execute_instr(16'h3D00 | file_addr); // ADDWF file, W
        // Update expected WREG
        wreg_val = wreg_in + file_val;
    endtask
    
    // Helper task: perform SUB operation
    task do_sub(input [7:0] file_addr, input [7:0] file_val, input [7:0] wreg_in);
        // Setup file register
        setup_file(file_addr, file_val);
        // Load WREG with value
        execute_instr(16'h0E00 | wreg_in); // MOVLW wreg_in
        // Execute SUBWF file, W
        execute_instr(16'h5D00 | file_addr); // SUBWF file, W
        // Update expected WREG
        wreg_val = wreg_in - file_val;
    endtask
    
    // Helper task: perform XOR operation
    task do_xor(input [7:0] file_addr, input [7:0] file_val, input [7:0] wreg_in);
        // Setup file register
        setup_file(file_addr, file_val);
        // Load WREG with value
        execute_instr(16'h0E00 | wreg_in); // MOVLW wreg_in
        // Execute XORWF file, W
        execute_instr(16'h1D00 | file_addr); // XORWF file, W
        // Update expected WREG
        wreg_val = wreg_in ^ file_val;
    endtask
    
    // Helper task: perform rotate left no carry
    task do_rlnc(input [7:0] file_addr, input [7:0] file_val);
        // Setup file register
        setup_file(file_addr, file_val);
        // Execute RLNCF file, W
        execute_instr(16'h4D00 | file_addr); // RLNCF file, W
        // Update expected WREG
        wreg_val = {file_val[6:0], 1'b0};
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        pc = 0;
        wreg_val = 8'h00;
        status_val = 8'h00;
        foreach (data_mem[i]) data_mem[i] = 8'h00;
        foreach (instr_mem[i]) instr_mem[i] = 16'h0000;
        
        reset_dut();
        
        // Test 1: status_all - all flags updated
        $display("Test: status_all");
        // Clear status first
        write_status(8'h00);
        // 0xFF + 0x01 = 0x00, sets Z, C, DC
        do_add(8'h01, 8'h01, 8'hFF);
        // Expected: Z=1, C=1, DC=1, N=0, OV=0
        check_status(8'b00001011, "status_all");
        check_flag("Z", 1, dut.rZ);
        check_flag("C", 1, dut.rC);
        check_flag("DC", 1, dut.rDC);
        check_flag("N", 0, dut.rN);
        check_flag("OV", 0, dut.rOV);
        test_count++;
        
        // Test 2: status_czn - C, Z, N flags updated
        $display("Test: status_czn");
        write_status(8'h00);
        // 0x80 + 0x80 = 0x00, sets Z, C, N=0
        do_add(8'h02, 8'h80, 8'h80);
        check_status(8'b00001011, "status_czn");
        check_flag("Z", 1, dut.rZ);
        check_flag("C", 1, dut.rC);
        check_flag("N", 0, dut.rN);
        test_count++;
        
        // Test 3: status_zn - Z and N flags updated
        $display("Test: status_zn");
        write_status(8'h00);
        // 0x01 - 0x01 = 0x00, sets Z
        do_sub(8'h03, 8'h01, 8'h01);
        check_status(8'b00000010, "status_zn");
        check_flag("Z", 1, dut.rZ);
        check_flag("N", 0, dut.rN);
        test_count++;
        
        // Test 4: status_z - only Z flag updated
        $display("Test: status_z");
        write_status(8'h00);
        // 0x00 XOR 0x00 = 0x00, sets Z
        do_xor(8'h04, 8'h00, 8'h00);
        check_status(8'b00000010, "status_z");
        check_flag("Z", 1, dut.rZ);
        test_count++;
        
        // Test 5: status_c - only C flag updated
        $display("Test: status_c");
        write_status(8'h00);
        // 0xFF rotate left = 0xFE, sets C
        do_rlnc(8'h05, 8'hFF);
        check_status(8'b00000001, "status_c");
        check_flag("C", 1, dut.rC);
        test_count++;
        
        // Test 6: status_write - direct write to STATUS
        $display("Test: status_write");
        write_status(8'hFF);
        check_status(8'hFF, "status_write");
        check_flag("Z", 1, dut.rZ);
        check_flag("C", 1, dut.rC);
        check_flag("DC", 1, dut.rDC);
        check_flag("N", 1, dut.rN);
        check_flag("OV", 1, dut.rOV);
        test_count++;
        
        // Test 7: status_restore - restore from saved context
        $display("Test: status_restore");
        // Write a known value to STATUS
        write_status(8'hA5);
        check_status(8'hA5, "status_restore");
        test_count++;
        
        // Test 8-15: all_flags_wn_0/1, wov_0/1, wz_0/1, wdc_0/1, wc_0/1
        $display("Test: all_flags_wn_0");
        write_status(8'h00);
        check_flag("N", 0, dut.rN);
        test_count++;
        
        $display("Test: all_flags_wn_1");
        write_status(8'h80);
        check_flag("N", 1, dut.rN);
        test_count++;
        
        $display("Test: all_flags_wov_0");
        write_status(8'h00);
        check_flag("OV", 0, dut.rOV);
        test_count++;
        
        $display("Test: all_flags_wov_1");
        write_status(8'h40);
        check_flag("OV", 1, dut.rOV);
        test_count++;
        
        $display("Test: all_flags_wz_0");
        write_status(8'h00);
        check_flag("Z", 0, dut.rZ);
        test_count++;
        
        $display("Test: all_flags_wz_1");
        write_status(8'h02);
        check_flag("Z", 1, dut.rZ);
        test_count++;
        
        $display("Test: all_flags_wdc_0");
        write_status(8'h00);
        check_flag("DC", 0, dut.rDC);
        test_count++;
        
        $display("Test: all_flags_wdc_1");
        write_status(8'h08);
        check_flag("DC", 1, dut.rDC);
        test_count++;
        
        $display("Test: all_flags_wc_0");
        write_status(8'h00);
        check_flag("C", 0, dut.rC);
        test_count++;
        
        $display("Test: all_flags_wc_1");
        write_status(8'h01);
        check_flag("C", 1, dut.rC);
        test_count++;
        
        // Final check
        $display("PASS: [REQ_STATUS_FLAGS]");
        $finish;
    end
    
endmodule
