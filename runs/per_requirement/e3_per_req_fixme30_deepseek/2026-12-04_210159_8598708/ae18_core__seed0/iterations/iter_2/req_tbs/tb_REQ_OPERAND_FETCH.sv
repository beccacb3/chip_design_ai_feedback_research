`timescale 1ns/1ps

module tb_REQ_OPERAND_FETCH;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // Testbench control
    integer test_count = 0;
    integer timeout_count = 0;
    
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task: Reset DUT
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (10) @(posedge clk_i);
        #1;
        rst_i = 0;
        repeat (10) @(posedge clk_i);
        #1;
    endtask
    
    // Task: Wait for instruction fetch with timeout
    task wait_for_ifetch();
        timeout_count = 0;
        while (iwb_stb_o !== 1) begin
            @(posedge clk_i);
            #1;
            timeout_count++;
            if (timeout_count > 200) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for instruction fetch strobe");
            end
        end
        // Wait one more cycle for DUT to sample address
        @(posedge clk_i);
        #1;
    endtask
    
    // Task: Complete instruction fetch cycle
    task complete_ifetch();
        // Assert acknowledge
        iwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 0;
        // Wait for strobe deassertion
        timeout_count = 0;
        while (iwb_stb_o === 1) begin
            @(posedge clk_i);
            #1;
            timeout_count++;
            if (timeout_count > 50) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for instruction fetch strobe deassertion");
            end
        end
    endtask
    
    // Task: Wait for data memory access with timeout
    task wait_for_dmem(output logic [DSIZ-1:0] addr, output logic we, output logic [7:0] wdata);
        timeout_count = 0;
        while (dwb_stb_o !== 1) begin
            @(posedge clk_i);
            #1;
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for data memory strobe");
            end
        end
        addr = dwb_adr_o;
        we = dwb_we_o;
        wdata = dwb_dat_o;
        // Wait one cycle for DUT to sample
        @(posedge clk_i);
        #1;
    endtask
    
    // Task: Complete data memory access
    task complete_dmem(input logic is_read, input logic [7:0] read_data);
        if (is_read) begin
            dwb_dat_i = read_data;
        end
        dwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        // Wait for strobe deassertion
        timeout_count = 0;
        while (dwb_stb_o === 1) begin
            @(posedge clk_i);
            #1;
            timeout_count++;
            if (timeout_count > 50) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout waiting for data memory strobe deassertion");
            end
        end
    endtask
    
    // Task: Execute a single instruction
    task execute_instruction(input [15:0] instr, input [7:0] dmem_data);
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Provide instruction
        iwb_dat_i = instr;
        wait_for_ifetch();
        complete_ifetch();
        
        // Check for data memory access
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            complete_dmem(!dwe, dmem_data);
        end
    endtask
    
    // Test 1: operand_from_wreg
    task test_operand_from_wreg();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // MOVWF - Move WREG to file register
        iwb_dat_i = 16'b0000_0001_0000_0001;
        wait_for_ifetch();
        complete_ifetch();
        
        // Check for data write
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (!dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: expected write operation");
            end
            if (daddr !== 12'h001) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: incorrect address %h", daddr);
            end
            complete_dmem(0, 8'h00);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 2: operand_from_file
    task test_operand_from_file();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // MOVF - Move file register to WREG
        iwb_dat_i = 16'b0000_1001_0000_0010;
        wait_for_ifetch();
        complete_ifetch();
        
        // Check for data read
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: expected read operation");
            end
            if (daddr !== 12'h002) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'hAA);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 3: operand_from_literal
    task test_operand_from_literal();
        // MOVLW - Move literal to WREG
        iwb_dat_i = 16'b0000_1110_0101_0101;
        wait_for_ifetch();
        complete_ifetch();
        
        // No data memory access expected for literal
        if (dwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_literal: unexpected data access");
        end
        test_count++;
    endtask
    
    // Test 4: operand_from_mask
    task test_operand_from_mask();
        // ANDLW - AND literal with WREG
        iwb_dat_i = 16'b0000_1001_1010_1010;
        wait_for_ifetch();
        complete_ifetch();
        
        // No data memory access expected
        if (dwb_stb_o) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: unexpected data access");
        end
        test_count++;
    endtask
    
    // Test 5: target_from_file
    task test_target_from_file();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // ADDWF f,d - Add WREG to file register
        iwb_dat_i = 16'b0001_1101_0000_0011;
        wait_for_ifetch();
        complete_ifetch();
        
        // Should write result to file register 0x03
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (!dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: expected write operation");
            end
            if (daddr !== 12'h003) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: incorrect address %h", daddr);
            end
            complete_dmem(0, 8'h00);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 6: target_from_literal
    task test_target_from_literal();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // MOVLB - Move literal to BSR
        iwb_dat_i = 16'b0000_0000_0000_0100;
        wait_for_ifetch();
        complete_ifetch();
        
        // Should write to BSR (address 0xFFE0)
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (!dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_literal: expected write operation");
            end
            if (daddr !== 12'hFE0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_literal: incorrect address %h", daddr);
            end
            complete_dmem(0, 8'h00);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_literal: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 7: target_from_wreg
    task test_target_from_wreg();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // MOVWF - Move WREG to file
        iwb_dat_i = 16'b0000_0001_0000_0101;
        wait_for_ifetch();
        complete_ifetch();
        
        // Should write WREG value to file 0x05
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (!dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg: expected write operation");
            end
            if (daddr !== 12'h005) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg: incorrect address %h", daddr);
            end
            complete_dmem(0, 8'h00);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 8: effective_addr_bsr
    task test_effective_addr_bsr();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // First set BSR to 0x01
        iwb_dat_i = 16'b0000_0000_0000_0001; // MOVLB 1
        wait_for_ifetch();
        complete_ifetch();
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            complete_dmem(0, 8'h00);
        end
        
        // Then access file register with BSR
        iwb_dat_i = 16'b0000_1001_0001_0000;
        wait_for_ifetch();
        complete_ifetch();
        
        // Expected address = BSR<<8 | 0x10 = 0x110
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: expected read operation");
            end
            if (daddr !== 12'h110) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h00);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 9: effective_addr_bsa
    task test_effective_addr_bsa();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access banked register using BSA (Bank Select Address)
        iwb_dat_i = 16'b0000_1001_0010_0000;
        wait_for_ifetch();
        complete_ifetch();
        
        // Expected address = 0x020 (access bank)
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa: expected read operation");
            end
            if (daddr !== 12'h020) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h00);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 10: effective_addr_lit
    task test_effective_addr_lit();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access literal address
        iwb_dat_i = 16'b0000_1001_0011_0000;
        wait_for_ifetch();
        complete_ifetch();
        
        // Expected address = 0x030
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit: expected read operation");
            end
            if (daddr !== 12'h030) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h00);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 11: indirect_fsr0
    task test_indirect_fsr0();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access INDF0
        iwb_dat_i = 16'b0000_1001_1110_1111; // 0xFFEF = INDF0
        wait_for_ifetch();
        complete_ifetch();
        
        // Should access address pointed by FSR0
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0: expected read operation");
            end
            // FSR0 default is 0, so address should be 0x000
            if (daddr !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h42);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 12: indirect_fsr1
    task test_indirect_fsr1();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access INDF1
        iwb_dat_i = 16'b0000_1001_1110_0111; // 0xFFE7 = INDF1
        wait_for_ifetch();
        complete_ifetch();
        
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1: expected read operation");
            end
            if (daddr !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h43);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 13: indirect_fsr2
    task test_indirect_fsr2();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access INDF2
        iwb_dat_i = 16'b0000_1001_1101_1111; // 0xFFDF = INDF2
        wait_for_ifetch();
        complete_ifetch();
        
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2: expected read operation");
            end
            if (daddr !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h44);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 14: preinc_fsr0
    task test_preinc_fsr0();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access PREINC0
        iwb_dat_i = 16'b0000_1001_1110_1100; // 0xFFEC = PREINC0
        wait_for_ifetch();
        complete_ifetch();
        
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0: expected read operation");
            end
            // FSR0 should be incremented before access
            if (daddr !== 12'h001) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h45);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 15: postinc_fsr1
    task test_postinc_fsr1();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access POSTINC1
        iwb_dat_i = 16'b0000_1001_1110_0110; // 0xFFE6 = POSTINC1
        wait_for_ifetch();
        complete_ifetch();
        
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1: expected read operation");
            end
            // FSR1 should be accessed then incremented
            if (daddr !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h46);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1: no data memory access");
        end
        test_count++;
    endtask
    
    // Test 16: postdec_fsr2
    task test_postdec_fsr2();
        logic [DSIZ-1:0] daddr;
        logic dwe;
        logic [7:0] dwdata;
        
        // Access POSTDEC2
        iwb_dat_i = 16'b0000_1001_1101_1101; // 0xFFDD = POSTDEC2
        wait_for_ifetch();
        complete_ifetch();
        
        if (dwb_stb_o) begin
            wait_for_dmem(daddr, dwe, dwdata);
            if (dwe) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2: expected read operation");
            end
            // FSR2 should be accessed then decremented
            if (daddr !== 12'h000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2: incorrect address %h", daddr);
            end
            complete_dmem(1, 8'h47);
        end else begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2: no data memory access");
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst_i = 0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Run all tests
        test_operand_from_wreg();
        test_operand_from_file();
        test_operand_from_literal();
        test_operand_from_mask();
        test_target_from_file();
        test_target_from_literal();
        test_target_from_wreg();
        test_effective_addr_bsr();
        test_effective_addr_bsa();
        test_effective_addr_lit();
        test_indirect_fsr0();
        test_indirect_fsr1();
        test_indirect_fsr2();
        test_preinc_fsr0();
        test_postinc_fsr1();
        test_postdec_fsr2();
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_FETCH]");
        $finish;
    end
    
endmodule
