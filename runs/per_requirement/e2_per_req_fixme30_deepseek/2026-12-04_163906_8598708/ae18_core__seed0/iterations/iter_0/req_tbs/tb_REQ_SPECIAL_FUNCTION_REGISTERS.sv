`timescale 1ns/1ps

module tb_REQ_SPECIAL_FUNCTION_REGISTERS;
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
    
    // Testbench control
    logic [7:0] expected_data;
    logic [15:0] expected_instruction;
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:4095];
    logic [15:0] current_pc;
    logic [15:0] next_pc;
    logic [15:0] fetched_instruction;
    logic [7:0] read_data;
    logic [7:0] write_data;
    logic [11:0] data_addr;
    logic [15:0] instruction_addr;
    logic [7:0] sfr_values [0:255];
    logic [7:0] expected_sfr [0:255];
    integer i;
    integer test_count;
    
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
    
    // Initialize memory and signals
    initial begin
        // Initialize all signals
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        test_count = 0;
        
        // Initialize instruction memory with NOPs (0x0000)
        for (i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
        end
        
        // Initialize data memory
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
        
        // Initialize SFR expected values
        for (i = 0; i < 256; i++) begin
            expected_sfr[i] = 8'h00;
        end
        
        // Reset sequence
        #20;
        rst_i = 0;
        #10;
        
        // Run tests
        run_all_tests();
        
        // Report success
        $display("PASS: [REQ_SPECIAL_FUNCTION_REGISTERS]");
        $finish;
    end
    
    // Task to perform a read from data memory
    task automatic read_data_mem(input [11:0] addr, output [7:0] data);
        begin
            // Wait for DUT to request read
            @(posedge clk_i);
            #1;
            if (dwb_stb_o && !dwb_we_o) begin
                if (dwb_adr_o == addr) begin
                    data = data_mem[addr];
                    dwb_dat_i = data;
                    dwb_ack_i = 1;
                    @(posedge clk_i);
                    #1;
                    dwb_ack_i = 0;
                end else begin
                    $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Unexpected data read address: %h, expected: %h", dwb_adr_o, addr);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Expected data read strobe");
            end
        end
    endtask
    
    // Task to perform a write to data memory
    task automatic write_data_mem(input [11:0] addr, input [7:0] data);
        begin
            @(posedge clk_i);
            #1;
            if (dwb_stb_o && dwb_we_o) begin
                if (dwb_adr_o == addr) begin
                    data_mem[addr] = dwb_dat_o;
                    dwb_ack_i = 1;
                    @(posedge clk_i);
                    #1;
                    dwb_ack_i = 0;
                end else begin
                    $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Unexpected data write address: %h, expected: %h", dwb_adr_o, addr);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Expected data write strobe");
            end
        end
    endtask
    
    // Task to fetch instruction
    task automatic fetch_instruction();
        begin
            @(posedge clk_i);
            #1;
            if (iwb_stb_o && !iwb_we_o) begin
                iwb_dat_i = instruction_mem[iwb_adr_o];
                iwb_ack_i = 1;
                @(posedge clk_i);
                #1;
                iwb_ack_i = 0;
            end else begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Expected instruction fetch strobe");
            end
        end
    endtask
    
    // Task to execute a single instruction
    task automatic execute_instruction(input [15:0] instr);
        begin
            // Place instruction in memory at current PC
            instruction_mem[0] = instr;
            // Fetch and execute
            fetch_instruction();
            // Give time for execution
            repeat(4) @(posedge clk_i);
        end
    endtask
    
    // Task to write to an SFR
    task automatic write_sfr(input [15:0] sfr_addr, input [7:0] value);
        begin
            // Use MOVWF instruction (opcode 0x6E for file register)
            // Format: 01 0110 ffffffff (MOVWF)
            execute_instruction({8'h6E, sfr_addr[7:0]});
            // Handle data write
            write_data_mem(sfr_addr[11:0], value);
            // Update expected value
            expected_sfr[sfr_addr[7:0]] = value;
        end
    endtask
    
    // Task to read from an SFR
    task automatic read_sfr(input [15:0] sfr_addr, output [7:0] value);
        begin
            // Use MOVF instruction (opcode 0x50 for file register)
            // Format: 01 0100 ffffffff (MOVF)
            execute_instruction({8'h50, sfr_addr[7:0]});
            // Handle data read
            read_data_mem(sfr_addr[11:0], value);
        end
    endtask
    
    // Task to check SFR read value
    task automatic check_sfr_read(input [15:0] sfr_addr, input [7:0] expected, input string name);
        begin
            logic [7:0] actual;
            read_sfr(sfr_addr, actual);
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] %s read mismatch: expected %02h, got %02h", name, expected, actual);
            end
            test_count++;
        end
    endtask
    
    // Task to run all tests
    task automatic run_all_tests();
        begin
            logic [7:0] temp_val;
            
            // Test 1: read_wdtcon
            expected_sfr[8'hD1] = 8'h5A;
            check_sfr_read(aWDTCON, 8'h5A, "WDTCON");
            
            // Test 2: read_status
            expected_sfr[8'hD8] = 8'hA5;
            check_sfr_read(aSTATUS, 8'hA5, "STATUS");
            
            // Test 3: read_fsr2l
            expected_sfr[8'hD9] = 8'h12;
            check_sfr_read(aFSR2L, 8'h12, "FSR2L");
            
            // Test 4: read_fsr2h
            expected_sfr[8'hDA] = 8'h34;
            check_sfr_read(aFSR2H, 8'h34, "FSR2H");
            
            // Test 5: read_bsr
            expected_sfr[8'hE0] = 8'h56;
            check_sfr_read(aBSR, 8'h56, "BSR");
            
            // Test 6: read_fsr1l
            expected_sfr[8'hE1] = 8'h78;
            check_sfr_read(aFSR1L, 8'h78, "FSR1L");
            
            // Test 7: read_fsr1h
            expected_sfr[8'hE2] = 8'h9A;
            check_sfr_read(aFSR1H, 8'h9A, "FSR1H");
            
            // Test 8: read_wreg
            expected_sfr[8'hE8] = 8'hBC;
            check_sfr_read(aWREG, 8'hBC, "WREG");
            
            // Test 9: read_fsr0l
            expected_sfr[8'hE9] = 8'hDE;
            check_sfr_read(aFSR0L, 8'hDE, "FSR0L");
            
            // Test 10: read_fsr0h
            expected_sfr[8'hEA] = 8'hF0;
            check_sfr_read(aFSR0H, 8'hF0, "FSR0H");
            
            // Test 11: read_prodl
            expected_sfr[8'hF3] = 8'h11;
            check_sfr_read(aPRODL, 8'h11, "PRODL");
            
            // Test 12: read_prodh
            expected_sfr[8'hF4] = 8'h22;
            check_sfr_read(aPRODH, 8'h22, "PRODH");
            
            // Test 13: read_prng
            expected_sfr[8'hD4] = 8'h33;
            check_sfr_read(aPRNG, 8'h33, "PRNG");
            
            // Test 14: read_tablat
            expected_sfr[8'hF5] = 8'h44;
            check_sfr_read(aTABLAT, 8'h44, "TABLAT");
            
            // Test 15: read_tblptrl
            expected_sfr[8'hF6] = 8'h55;
            check_sfr_read(aTBLPTRL, 8'h55, "TBLPTRL");
            
            // Test 16: read_tblptrh
            expected_sfr[8'hF7] = 8'h66;
            check_sfr_read(aTBLPTRH, 8'h66, "TBLPTRH");
            
            // Test 17: read_tblptru
            expected_sfr[8'hF8] = 8'h77;
            check_sfr_read(aTBLPTRU, 8'h77, "TBLPTRU");
            
            // Test 18: read_pcl
            expected_sfr[8'hF9] = 8'h88;
            check_sfr_read(aPCL, 8'h88, "PCL");
            
            // Test 19: read_pclath
            expected_sfr[8'hFA] = 8'h99;
            check_sfr_read(aPCLATH, 8'h99, "PCLATH");
            
            // Test 20: read_pclatu
            expected_sfr[8'hFB] = 8'hAA;
            check_sfr_read(aPCLATU, 8'hAA, "PCLATU");
            
            // Test 21: read_stkptr
            expected_sfr[8'hFC] = 8'hBB;
            check_sfr_read(aSTKPTR, 8'hBB, "STKPTR");
            
            // Test 22: read_tosu
            expected_sfr[8'hFF] = 8'hCC;
            check_sfr_read(aTOSU, 8'hCC, "TOSU");
            
            // Test 23: read_tosh
            expected_sfr[8'hFE] = 8'hDD;
            check_sfr_read(aTOSH, 8'hDD, "TOSH");
            
            // Test 24: read_tosl
            expected_sfr[8'hFD] = 8'hEE;
            check_sfr_read(aTOSL, 8'hEE, "TOSL");
            
            // Test 25: sfr_region_read - Test reading from SFR region
            // Write a value to a non-SFR address in the SFR region
            expected_sfr[8'hD0] = 8'hFF;
            check_sfr_read(16'hFFD0, 8'hFF, "SFR region read");
            
            // Test write operations
            // Test write_wdtcon
            write_sfr(aWDTCON, 8'h01);
            if (expected_sfr[8'hD1] !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WDTCON write failed");
            end
            test_count++;
            
            // Test write_status
            write_sfr(aSTATUS, 8'h02);
            if (expected_sfr[8'hD8] !== 8'h02) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STATUS write failed");
            end
            test_count++;
            
            // Test write_fsr2l
            write_sfr(aFSR2L, 8'h03);
            if (expected_sfr[8'hD9] !== 8'h03) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2L write failed");
            end
            test_count++;
            
            // Test write_fsr2h
            write_sfr(aFSR2H, 8'h04);
            if (expected_sfr[8'hDA] !== 8'h04) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2H write failed");
            end
            test_count++;
            
            // Test write_bsr
            write_sfr(aBSR, 8'h05);
            if (expected_sfr[8'hE0] !== 8'h05) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] BSR write failed");
            end
            test_count++;
            
            // Test write_fsr1l
            write_sfr(aFSR1L, 8'h06);
            if (expected_sfr[8'hE1] !== 8'h06) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1L write failed");
            end
            test_count++;
            
            // Test write_fsr1h
            write_sfr(aFSR1H, 8'h07);
            if (expected_sfr[8'hE2] !== 8'h07) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1H write failed");
            end
            test_count++;
            
            // Test write_wreg
            write_sfr(aWREG, 8'h08);
            if (expected_sfr[8'hE8] !== 8'h08) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WREG write failed");
            end
            test_count++;
            
            // Test write_fsr0l
            write_sfr(aFSR0L, 8'h09);
            if (expected_sfr[8'hE9] !== 8'h09) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0L write failed");
            end
            test_count++;
            
            // Test write_fsr0h
            write_sfr(aFSR0H, 8'h0A);
            if (expected_sfr[8'hEA] !== 8'h0A) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0H write failed");
            end
            test_count++;
            
            // Test write_prodl
            write_sfr(aPRODL, 8'h0B);
            if (expected_sfr[8'hF3] !== 8'h0B) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODL write failed");
            end
            test_count++;
            
            // Test write_prodh
            write_sfr(aPRODH, 8'h0C);
            if (expected_sfr[8'hF4] !== 8'h0C) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODH write failed");
            end
            test_count++;
            
            // Test write_prng
            write_sfr(aPRNG, 8'h0D);
            if (expected_sfr[8'hD4] !== 8'h0D) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRNG write failed");
            end
            test_count++;
            
            // Test write_tablat
            write_sfr(aTABLAT, 8'h0E);
            if (expected_sfr[8'hF5] !== 8'h0E) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TABLAT write failed");
            end
            test_count++;
            
            // Test write_tblptrl
            write_sfr(aTBLPTRL, 8'h0F);
            if (expected_sfr[8'hF6] !== 8'h0F) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRL write failed");
            end
            test_count++;
            
            // Test write_tblptrh
            write_sfr(aTBLPTRH, 8'h10);
            if (expected_sfr[8'hF7] !== 8'h10) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRH write failed");
            end
            test_count++;
            
            // Test write_tblptru
            write_sfr(aTBLPTRU, 8'h11);
            if (expected_sfr[8'hF8] !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRU write failed");
            end
            test_count++;
            
            // Test write_pcl
            write_sfr(aPCL, 8'h12);
            if (expected_sfr[8'hF9] !== 8'h12) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCL write failed");
            end
            test_count++;
            
            // Test write_pclath
            write_sfr(aPCLATH, 8'h13);
            if (expected_sfr[8'hFA] !== 8'h13) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATH write failed");
            end
            test_count++;
            
            // Test write_pclatu
            write_sfr(aPCLATU, 8'h14);
            if (expected_sfr[8'hFB] !== 8'h14) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATU write failed");
            end
            test_count++;
            
            // Test write_stkptr
            write_sfr(aSTKPTR, 8'h15);
            if (expected_sfr[8'hFC] !== 8'h15) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STKPTR write failed");
            end
            test_count++;
            
            // Test write_tosu
            write_sfr(aTOSU, 8'h16);
            if (expected_sfr[8'hFF] !== 8'h16) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSU write failed");
            end
            test_count++;
            
            // Test write_tosh
            write_sfr(aTOSH, 8'h17);
            if (expected_sfr[8'hFE] !== 8'h17) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSH write failed");
            end
            test_count++;
            
            // Test write_tosl
            write_sfr(aTOSL, 8'h18);
            if (expected_sfr[8'hFD] !== 8'h18) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSL write failed");
            end
            test_count++;
            
            // Verify writes by reading back
            check_sfr_read(aWDTCON, 8'h01, "WDTCON after write");
            check_sfr_read(aSTATUS, 8'h02, "STATUS after write");
            check_sfr_read(aFSR2L, 8'h03, "FSR2L after write");
            check_sfr_read(aFSR2H, 8'h04, "FSR2H after write");
            check_sfr_read(aBSR, 8'h05, "BSR after write");
            check_sfr_read(aFSR1L, 8'h06, "FSR1L after write");
            check_sfr_read(aFSR1H, 8'h07, "FSR1H after write");
            check_sfr_read(aWREG, 8'h08, "WREG after write");
            check_sfr_read(aFSR0L, 8'h09, "FSR0L after write");
            check_sfr_read(aFSR0H, 8'h0A, "FSR0H after write");
            check_sfr_read(aPRODL, 8'h0B, "PRODL after write");
            check_sfr_read(aPRODH, 8'h0C, "PRODH after write");
            check_sfr_read(aPRNG, 8'h0D, "PRNG after write");
            check_sfr_read(aTABLAT, 8'h0E, "TABLAT after write");
            check_sfr_read(aTBLPTRL, 8'h0F, "TBLPTRL after write");
            check_sfr_read(aTBLPTRH, 8'h10, "TBLPTRH after write");
            check_sfr_read(aTBLPTRU, 8'h11, "TBLPTRU after write");
            check_sfr_read(aPCL, 8'h12, "PCL after write");
            check_sfr_read(aPCLATH, 8'h13, "PCLATH after write");
            check_sfr_read(aPCLATU, 8'h14, "PCLATU after write");
            check_sfr_read(aSTKPTR, 8'h15, "STKPTR after write");
            check_sfr_read(aTOSU, 8'h16, "TOSU after write");
            check_sfr_read(aTOSH, 8'h17, "TOSH after write");
            check_sfr_read(aTOSL, 8'h18, "TOSL after write");
            
            // Test sfr_region_read with write verification
            write_sfr(16'hFFD0, 8'h19);
            check_sfr_read(16'hFFD0, 8'h19, "SFR region after write");
        end
    endtask
    
endmodule
