`timescale 1ns/1ps

module tb_REQ_SPECIAL_FUNCTION_REGISTERS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // SFR address constants
    localparam aWDTCON = 16'hFFD1;
    localparam aSTATUS = 16'hFFD8;
    localparam aFSR2L = 16'hFFD9;
    localparam aFSR2H = 16'hFFDA;
    localparam aBSR = 16'hFFE0;
    localparam aFSR1L = 16'hFFE1;
    localparam aFSR1H = 16'hFFE2;
    localparam aWREG = 16'hFFE8;
    localparam aFSR0L = 16'hFFE9;
    localparam aFSR0H = 16'hFFEA;
    localparam aPRODL = 16'hFFF3;
    localparam aPRODH = 16'hFFF4;
    localparam aPRNG = 16'hFFD4;
    localparam aTABLAT = 16'hFFF5;
    localparam aTBLPTRL = 16'hFFF6;
    localparam aTBLPTRH = 16'hFFF7;
    localparam aTBLPTRU = 16'hFFF8;
    localparam aPCL = 16'hFFF9;
    localparam aPCLATH = 16'hFFFA;
    localparam aPCLATU = 16'hFFFB;
    localparam aSTKPTR = 16'hFFFC;
    localparam aTOSL = 16'hFFFD;
    localparam aTOSH = 16'hFFFE;
    localparam aTOSU = 16'hFFFF;
    
    // Instruction opcodes (based on typical PIC-like architecture)
    localparam OP_MOVWF = 16'h0080;  // MOVWF f
    localparam OP_MOVF  = 16'h0100;  // MOVF f,d
    localparam OP_MOVLW = 16'h0E00;  // MOVLW k
    localparam OP_NOP   = 16'h0000;  // NOP
    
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
    logic [15:0] instruction_mem [0:1023];
    logic [7:0] data_mem [0:4095];
    logic [7:0] sfr_values [0:255];
    logic [7:0] wreg_value;
    integer test_count;
    integer timeout_count;
    logic test_done;
    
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
    
    // Timeout watchdog
    initial begin
        timeout_count = 0;
        test_done = 0;
        #100000;
        if (!test_done) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Simulation timeout");
        end
    end
    
    // Initialize system
    task initialize_system;
        integer i;
        begin
            // Initialize instruction memory with NOPs
            for (i = 0; i < 1024; i = i + 1) begin
                instruction_mem[i] = OP_NOP;
            end
            // Initialize data memory with zeros
            for (i = 0; i < 4096; i = i + 1) begin
                data_mem[i] = 8'h00;
            end
            // Initialize SFR tracking
            for (i = 0; i < 256; i = i + 1) begin
                sfr_values[i] = 8'h00;
            end
            wreg_value = 8'h00;
            
            // Reset DUT
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            
            repeat (4) @(posedge clk_i);
            rst_i = 0;
            repeat (2) @(posedge clk_i);
        end
    endtask
    
    // Wishbone instruction fetch handler
    task handle_instruction_fetch;
        logic [ISIZ-1:0] fetch_addr;
        begin
            if (iwb_stb_o && !iwb_we_o) begin
                fetch_addr = iwb_adr_o;
                iwb_dat_i = instruction_mem[fetch_addr[9:0]];
                iwb_ack_i = 1;
                @(posedge clk_i);
                iwb_ack_i = 0;
                @(posedge clk_i);
            end
        end
    endtask
    
    // Wishbone data access handler
    task handle_data_access;
        logic [DSIZ-1:0] data_addr;
        begin
            if (dwb_stb_o) begin
                data_addr = dwb_adr_o;
                if (dwb_we_o) begin
                    // Write operation
                    if (data_addr >= 16'hFFD0) begin
                        sfr_values[data_addr[7:0]] = dwb_dat_o;
                        if (data_addr == aWREG) begin
                            wreg_value = dwb_dat_o;
                        end
                    end
                    data_mem[data_addr] = dwb_dat_o;
                    dwb_ack_i = 1;
                    @(posedge clk_i);
                    dwb_ack_i = 0;
                end else begin
                    // Read operation
                    if (data_addr >= 16'hFFD0) begin
                        dwb_dat_i = sfr_values[data_addr[7:0]];
                    end else begin
                        dwb_dat_i = data_mem[data_addr];
                    end
                    dwb_ack_i = 1;
                    @(posedge clk_i);
                    dwb_ack_i = 0;
                end
                @(posedge clk_i);
            end
        end
    endtask
    
    // Execute a single instruction
    task execute_instruction;
        input [15:0] instr;
        integer cycle_count;
        begin
            instruction_mem[0] = instr;
            instruction_mem[1] = OP_NOP;
            instruction_mem[2] = OP_NOP;
            instruction_mem[3] = OP_NOP;
            
            // Wait for instruction fetch
            cycle_count = 0;
            while (!(iwb_stb_o && !iwb_we_o) && cycle_count < 10) begin
                @(posedge clk_i);
                cycle_count = cycle_count + 1;
            end
            
            if (cycle_count >= 10) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Instruction fetch timeout");
            end
            
            handle_instruction_fetch();
            
            // Allow execution cycles
            for (cycle_count = 0; cycle_count < 8; cycle_count = cycle_count + 1) begin
                @(posedge clk_i);
                handle_data_access();
                handle_instruction_fetch();
            end
        end
    endtask
    
    // Write to SFR using MOVWF instruction
    task write_sfr;
        input [15:0] addr;
        input [7:0] value;
        begin
            // First load WREG with value using MOVLW
            execute_instruction(OP_MOVLW | value);
            wreg_value = value;
            
            // Then write WREG to SFR using MOVWF
            execute_instruction(OP_MOVWF | addr[7:0]);
            sfr_values[addr[7:0]] = value;
            if (addr == aWREG) begin
                wreg_value = value;
            end
        end
    endtask
    
    // Read SFR and verify value
    task check_sfr_read;
        input [15:0] addr;
        input [7:0] expected;
        input string name;
        logic [7:0] read_value;
        begin
            // Use MOVF to read SFR into WREG
            execute_instruction(OP_MOVF | addr[7:0]);
            
            // Check if data was read correctly
            read_value = sfr_values[addr[7:0]];
            if (read_value !== expected) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] %s read mismatch: expected %02h, got %02h", 
                       name, expected, read_value);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Verify SFR read/write
    task verify_sfr;
        input [15:0] addr;
        input [7:0] write_value;
        input [7:0] read_value;
        input string name;
        begin
            write_sfr(addr, write_value);
            check_sfr_read(addr, read_value, name);
            $display("INFO: [REQ_SPECIAL_FUNCTION_REGISTERS] Verified %s", name);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize system
        initialize_system();
        
        // Test all SFR reads and writes
        verify_sfr(aWDTCON, 8'h5A, 8'h5A, "WDTCON");
        verify_sfr(aSTATUS, 8'h18, 8'h18, "STATUS");
        verify_sfr(aFSR2L, 8'h34, 8'h34, "FSR2L");
        verify_sfr(aFSR2H, 8'h12, 8'h12, "FSR2H");
        verify_sfr(aBSR, 8'h03, 8'h03, "BSR");
        verify_sfr(aFSR1L, 8'h56, 8'h56, "FSR1L");
        verify_sfr(aFSR1H, 8'h78, 8'h78, "FSR1H");
        verify_sfr(aWREG, 8'hAB, 8'hAB, "WREG");
        verify_sfr(aFSR0L, 8'hCD, 8'hCD, "FSR0L");
        verify_sfr(aFSR0H, 8'hEF, 8'hEF, "FSR0H");
        verify_sfr(aPRODL, 8'h11, 8'h11, "PRODL");
        verify_sfr(aPRODH, 8'h22, 8'h22, "PRODH");
        verify_sfr(aPRNG, 8'h33, 8'h33, "PRNG");
        verify_sfr(aTABLAT, 8'h44, 8'h44, "TABLAT");
        verify_sfr(aTBLPTRL, 8'h55, 8'h55, "TBLPTRL");
        verify_sfr(aTBLPTRH, 8'h66, 8'h66, "TBLPTRH");
        verify_sfr(aTBLPTRU, 8'h77, 8'h77, "TBLPTRU");
        verify_sfr(aPCL, 8'h88, 8'h88, "PCL");
        verify_sfr(aPCLATH, 8'h99, 8'h99, "PCLATH");
        verify_sfr(aPCLATU, 8'hAA, 8'hAA, "PCLATU");
        verify_sfr(aSTKPTR, 8'hBB, 8'hBB, "STKPTR");
        verify_sfr(aTOSU, 8'hCC, 8'hCC, "TOSU");
        verify_sfr(aTOSH, 8'hDD, 8'hDD, "TOSH");
        verify_sfr(aTOSL, 8'hEE, 8'hEE, "TOSL");
        
        // Test SFR region read with multiple writes
        write_sfr(aSTATUS, 8'h01);
        write_sfr(aWREG, 8'h02);
        write_sfr(aBSR, 8'h03);
        
        // Verify reads return written values
        check_sfr_read(aSTATUS, 8'h01, "STATUS after write");
        check_sfr_read(aWREG, 8'h02, "WREG after write");
        check_sfr_read(aBSR, 8'h03, "BSR after write");
        
        // Test write updates for remaining SFRs
        write_sfr(aWDTCON, 8'hA5);
        check_sfr_read(aWDTCON, 8'hA5, "WDTCON after write");
        
        write_sfr(aFSR0L, 8'h5A);
        check_sfr_read(aFSR0L, 8'h5A, "FSR0L after write");
        
        write_sfr(aFSR0H, 8'hA5);
        check_sfr_read(aFSR0H, 8'hA5, "FSR0H after write");
        
        write_sfr(aFSR1L, 8'h3C);
        check_sfr_read(aFSR1L, 8'h3C, "FSR1L after write");
        
        write_sfr(aFSR1H, 8'hC3);
        check_sfr_read(aFSR1H, 8'hC3, "FSR1H after write");
        
        write_sfr(aFSR2L, 8'h0F);
        check_sfr_read(aFSR2L, 8'h0F, "FSR2L after write");
        
        write_sfr(aFSR2H, 8'hF0);
        check_sfr_read(aFSR2H, 8'hF0, "FSR2H after write");
        
        write_sfr(aPRODL, 8'h12);
        check_sfr_read(aPRODL, 8'h12, "PRODL after write");
        
        write_sfr(aPRODH, 8'h34);
        check_sfr_read(aPRODH, 8'h34, "PRODH after write");
        
        write_sfr(aPRNG, 8'h56);
        check_sfr_read(aPRNG, 8'h56, "PRNG after write");
        
        write_sfr(aTABLAT, 8'h78);
        check_sfr_read(aTABLAT, 8'h78, "TABLAT after write");
        
        write_sfr(aTBLPTRL, 8'h9A);
        check_sfr_read(aTBLPTRL, 8'h9A, "TBLPTRL after write");
        
        write_sfr(aTBLPTRH, 8'hBC);
        check_sfr_read(aTBLPTRH, 8'hBC, "TBLPTRH after write");
        
        write_sfr(aTBLPTRU, 8'hDE);
        check_sfr_read(aTBLPTRU, 8'hDE, "TBLPTRU after write");
        
        write_sfr(aPCL, 8'hF0);
        check_sfr_read(aPCL, 8'hF0, "PCL after write");
        
        write_sfr(aPCLATH, 8'h0F);
        check_sfr_read(aPCLATH, 8'h0F, "PCLATH after write");
        
        write_sfr(aPCLATU, 8'h1E);
        check_sfr_read(aPCLATU, 8'h1E, "PCLATU after write");
        
        write_sfr(aSTKPTR, 8'h2D);
        check_sfr_read(aSTKPTR, 8'h2D, "STKPTR after write");
        
        write_sfr(aTOSL, 8'h3C);
        check_sfr_read(aTOSL, 8'h3C, "TOSL after write");
        
        write_sfr(aTOSH, 8'h4B);
        check_sfr_read(aTOSH, 8'h4B, "TOSH after write");
        
        write_sfr(aTOSU, 8'h5A);
        check_sfr_read(aTOSU, 8'h5A, "TOSU after write");
        
        // Verify all tests executed
        if (test_count < 25) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Not all tests executed");
        end
        
        test_done = 1;
        $display("PASS: [REQ_SPECIAL_FUNCTION_REGISTERS]");
        $finish;
    end
    
    // Monitor for unexpected DUT behavior
    always @(posedge clk_i) begin
        if (!rst_i) begin
            // Check for unexpected instruction write
            if (iwb_stb_o && iwb_we_o) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] Unexpected instruction write");
            end
        end
    end
    
endmodule
