`timescale 1ns/1ps

module tb_REQ_SPECIAL_FUNCTION_REGISTERS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // Local SFR address constants (from specification)
    localparam A_WDTCON   = 16'hFFD1;
    localparam A_STATUS   = 16'hFFD8;
    localparam A_FSR2L    = 16'hFFD9;
    localparam A_FSR2H    = 16'hFFDA;
    localparam A_BSR      = 16'hFFE0;
    localparam A_FSR1L    = 16'hFFE1;
    localparam A_FSR1H    = 16'hFFE2;
    localparam A_WREG     = 16'hFFE8;
    localparam A_FSR0L    = 16'hFFE9;
    localparam A_FSR0H    = 16'hFFEA;
    localparam A_PRODL    = 16'hFFF3;
    localparam A_PRODH    = 16'hFFF4;
    localparam A_PRNG     = 16'hFFD4;
    localparam A_TABLAT   = 16'hFFF5;
    localparam A_TBLPTRL  = 16'hFFF6;
    localparam A_TBLPTRH  = 16'hFFF7;
    localparam A_TBLPTRU  = 16'hFFF8;
    localparam A_PCL      = 16'hFFF9;
    localparam A_PCLATH   = 16'hFFFA;
    localparam A_PCLATU   = 16'hFFFB;
    localparam A_STKPTR   = 16'hFFFC;
    localparam A_TOSL     = 16'hFFFD;
    localparam A_TOSH     = 16'hFFFE;
    localparam A_TOSU     = 16'hFFFF;
    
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
    task automatic fetch_instruction;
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
    task automatic run_all_tests;
        begin
            logic [7:0] temp_val;
            
            // First write known values to all SFRs, then read them back
            // Test write operations
            write_sfr(A_WDTCON, 8'h01);
            write_sfr(A_STATUS, 8'h02);
            write_sfr(A_FSR2L, 8'h03);
            write_sfr(A_FSR2H, 8'h04);
            write_sfr(A_BSR, 8'h05);
            write_sfr(A_FSR1L, 8'h06);
            write_sfr(A_FSR1H, 8'h07);
            write_sfr(A_WREG, 8'h08);
            write_sfr(A_FSR0L, 8'h09);
            write_sfr(A_FSR0H, 8'h0A);
            write_sfr(A_PRODL, 8'h0B);
            write_sfr(A_PRODH, 8'h0C);
            write_sfr(A_PRNG, 8'h0D);
            write_sfr(A_TABLAT, 8'h0E);
            write_sfr(A_TBLPTRL, 8'h0F);
            write_sfr(A_TBLPTRH, 8'h10);
            write_sfr(A_TBLPTRU, 8'h11);
            write_sfr(A_PCL, 8'h12);
            write_sfr(A_PCLATH, 8'h13);
            write_sfr(A_PCLATU, 8'h14);
            write_sfr(A_STKPTR, 8'h15);
            write_sfr(A_TOSU, 8'h16);
            write_sfr(A_TOSH, 8'h17);
            write_sfr(A_TOSL, 8'h18);
            
            // Verify writes by reading back
            check_sfr_read(A_WDTCON, 8'h01, "WDTCON");
            check_sfr_read(A_STATUS, 8'h02, "STATUS");
            check_sfr_read(A_FSR2L, 8'h03, "FSR2L");
            check_sfr_read(A_FSR2H, 8'h04, "FSR2H");
            check_sfr_read(A_BSR, 8'h05, "BSR");
            check_sfr_read(A_FSR1L, 8'h06, "FSR1L");
            check_sfr_read(A_FSR1H, 8'h07, "FSR1H");
            check_sfr_read(A_WREG, 8'h08, "WREG");
            check_sfr_read(A_FSR0L, 8'h09, "FSR0L");
            check_sfr_read(A_FSR0H, 8'h0A, "FSR0H");
            check_sfr_read(A_PRODL, 8'h0B, "PRODL");
            check_sfr_read(A_PRODH, 8'h0C, "PRODH");
            check_sfr_read(A_PRNG, 8'h0D, "PRNG");
            check_sfr_read(A_TABLAT, 8'h0E, "TABLAT");
            check_sfr_read(A_TBLPTRL, 8'h0F, "TBLPTRL");
            check_sfr_read(A_TBLPTRH, 8'h10, "TBLPTRH");
            check_sfr_read(A_TBLPTRU, 8'h11, "TBLPTRU");
            check_sfr_read(A_PCL, 8'h12, "PCL");
            check_sfr_read(A_PCLATH, 8'h13, "PCLATH");
            check_sfr_read(A_PCLATU, 8'h14, "PCLATU");
            check_sfr_read(A_STKPTR, 8'h15, "STKPTR");
            check_sfr_read(A_TOSU, 8'h16, "TOSU");
            check_sfr_read(A_TOSH, 8'h17, "TOSH");
            check_sfr_read(A_TOSL, 8'h18, "TOSL");
            
            // Test sfr_region_read - Test reading from SFR region
            // Write a value to a non-SFR address in the SFR region
            write_sfr(16'hFFD0, 8'h19);
            check_sfr_read(16'hFFD0, 8'h19, "SFR region read");
            
            // Additional write verification for each SFR
            write_sfr(A_WDTCON, 8'h1A);
            check_sfr_read(A_WDTCON, 8'h1A, "WDTCON after second write");
            
            write_sfr(A_STATUS, 8'h1B);
            check_sfr_read(A_STATUS, 8'h1B, "STATUS after second write");
            
            write_sfr(A_FSR2L, 8'h1C);
            check_sfr_read(A_FSR2L, 8'h1C, "FSR2L after second write");
            
            write_sfr(A_FSR2H, 8'h1D);
            check_sfr_read(A_FSR2H, 8'h1D, "FSR2H after second write");
            
            write_sfr(A_BSR, 8'h1E);
            check_sfr_read(A_BSR, 8'h1E, "BSR after second write");
            
            write_sfr(A_FSR1L, 8'h1F);
            check_sfr_read(A_FSR1L, 8'h1F, "FSR1L after second write");
            
            write_sfr(A_FSR1H, 8'h20);
            check_sfr_read(A_FSR1H, 8'h20, "FSR1H after second write");
            
            write_sfr(A_WREG, 8'h21);
            check_sfr_read(A_WREG, 8'h21, "WREG after second write");
            
            write_sfr(A_FSR0L, 8'h22);
            check_sfr_read(A_FSR0L, 8'h22, "FSR0L after second write");
            
            write_sfr(A_FSR0H, 8'h23);
            check_sfr_read(A_FSR0H, 8'h23, "FSR0H after second write");
            
            write_sfr(A_PRODL, 8'h24);
            check_sfr_read(A_PRODL, 8'h24, "PRODL after second write");
            
            write_sfr(A_PRODH, 8'h25);
            check_sfr_read(A_PRODH, 8'h25, "PRODH after second write");
            
            write_sfr(A_PRNG, 8'h26);
            check_sfr_read(A_PRNG, 8'h26, "PRNG after second write");
            
            write_sfr(A_TABLAT, 8'h27);
            check_sfr_read(A_TABLAT, 8'h27, "TABLAT after second write");
            
            write_sfr(A_TBLPTRL, 8'h28);
            check_sfr_read(A_TBLPTRL, 8'h28, "TBLPTRL after second write");
            
            write_sfr(A_TBLPTRH, 8'h29);
            check_sfr_read(A_TBLPTRH, 8'h29, "TBLPTRH after second write");
            
            write_sfr(A_TBLPTRU, 8'h2A);
            check_sfr_read(A_TBLPTRU, 8'h2A, "TBLPTRU after second write");
            
            write_sfr(A_PCL, 8'h2B);
            check_sfr_read(A_PCL, 8'h2B, "PCL after second write");
            
            write_sfr(A_PCLATH, 8'h2C);
            check_sfr_read(A_PCLATH, 8'h2C, "PCLATH after second write");
            
            write_sfr(A_PCLATU, 8'h2D);
            check_sfr_read(A_PCLATU, 8'h2D, "PCLATU after second write");
            
            write_sfr(A_STKPTR, 8'h2E);
            check_sfr_read(A_STKPTR, 8'h2E, "STKPTR after second write");
            
            write_sfr(A_TOSU, 8'h2F);
            check_sfr_read(A_TOSU, 8'h2F, "TOSU after second write");
            
            write_sfr(A_TOSH, 8'h30);
            check_sfr_read(A_TOSH, 8'h30, "TOSH after second write");
            
            write_sfr(A_TOSL, 8'h31);
            check_sfr_read(A_TOSL, 8'h31, "TOSL after second write");
        end
    endtask
    
endmodule
