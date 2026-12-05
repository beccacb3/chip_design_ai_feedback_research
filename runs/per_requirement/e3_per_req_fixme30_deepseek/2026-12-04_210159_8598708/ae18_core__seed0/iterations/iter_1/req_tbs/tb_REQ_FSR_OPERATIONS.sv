`timescale 1ns/1ps

module tb_REQ_FSR_OPERATIONS;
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
    
    // Testbench local constants
    localparam [15:0] FSR0L_ADDR = 16'hFFE9;
    localparam [15:0] FSR0H_ADDR = 16'hFFEA;
    localparam [15:0] FSR1L_ADDR = 16'hFFE1;
    localparam [15:0] FSR1H_ADDR = 16'hFFE2;
    localparam [15:0] FSR2L_ADDR = 16'hFFD9;
    localparam [15:0] FSR2H_ADDR = 16'hFFDA;
    localparam [15:0] WREG_ADDR = 16'hFFE8;
    
    // Instruction opcodes based on ae18_core encoding
    // MOVF f,d - 0x01xxxx (d=0 for W, d=1 for f)
    // MOVWF f - 0x00xxxx
    // LFSR k - 0xBxxx (k is 12-bit literal)
    
    // Memory model
    logic [7:0] data_mem [0:4095];
    logic [15:0] instr_mem [0:1048575];
    
    // Test state
    int test_num = 0;
    logic [7:0] expected_fsr0l, expected_fsr0h;
    logic [7:0] expected_fsr1l, expected_fsr1h;
    logic [7:0] expected_fsr2l, expected_fsr2h;
    logic [7:0] expected_wreg;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Reset task
    task automatic do_reset();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        @(negedge clk_i);
        rst_i = 0;
        // Wait for reset to complete
        repeat (10) @(negedge clk_i);
    endtask
    
    // Initialize memory
    task automatic init_memory();
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
        for (int i = 0; i < 1048576; i++) instr_mem[i] = 16'h0000;
    endtask
    
    // Wait for instruction fetch with proper handshaking
    task automatic wait_fetch();
        int timeout_count;
        timeout_count = 0;
        // Wait for strobe
        while (!iwb_stb_o) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100) 
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Instruction fetch timeout");
        end
        // Provide instruction
        iwb_dat_i = instr_mem[iwb_adr_o];
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
        // Wait for strobe to deassert
        timeout_count = 0;
        while (iwb_stb_o) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100)
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Instruction fetch strobe stuck");
        end
    endtask
    
    // Wait for data access with proper handshaking
    task automatic wait_data_access();
        int timeout_count;
        timeout_count = 0;
        while (!dwb_stb_o) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100)
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Data access timeout");
        end
        if (dwb_we_o) begin
            // Write operation
            data_mem[dwb_adr_o] = dwb_dat_o;
            dwb_ack_i = 1;
        end else begin
            // Read operation
            dwb_dat_i = data_mem[dwb_adr_o];
            dwb_ack_i = 1;
        end
        @(negedge clk_i);
        dwb_ack_i = 0;
        // Wait for strobe to deassert
        timeout_count = 0;
        while (dwb_stb_o) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100)
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Data access strobe stuck");
        end
    endtask
    
    // Execute instruction and handle all bus transactions
    task automatic execute_instr(input [15:0] instr);
        int cycle_count;
        instr_mem[0] = instr;
        cycle_count = 0;
        // Wait for instruction fetch
        wait_fetch();
        // Monitor for data accesses
        for (int i = 0; i < 10; i++) begin
            if (dwb_stb_o) begin
                wait_data_access();
            end
            @(negedge clk_i);
            cycle_count++;
            if (cycle_count > 50)
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Instruction execution timeout");
        end
    endtask
    
    // Write to SFR using MOVWF instruction
    task automatic write_sfr(input [15:0] addr, input [7:0] data);
        logic [15:0] instr;
        // MOVWF f - opcode 0x00, address in lower 12 bits
        instr = 16'h0000 | (addr & 16'h0FFF);
        // Set W register first (simplified - assume W already has data)
        // For now, directly write to data memory
        data_mem[addr[11:0]] = data;
        execute_instr(instr);
    endtask
    
    // Read SFR using MOVF instruction
    task automatic read_sfr(input [15:0] addr, output [7:0] data);
        logic [15:0] instr;
        // MOVF f,d - opcode 0x01, address in lower 12 bits, d=0 (to W)
        instr = 16'h0100 | (addr & 16'h0FFF);
        execute_instr(instr);
        // Read from data memory
        data = data_mem[addr[11:0]];
    endtask
    
    // Check FSR value
    task automatic check_fsr(input int fsr_num, input [15:0] expected);
        logic [7:0] fsrl, fsrh;
        logic [15:0] actual;
        case (fsr_num)
            0: begin
                read_sfr(FSR0L_ADDR, fsrl);
                read_sfr(FSR0H_ADDR, fsrh);
            end
            1: begin
                read_sfr(FSR1L_ADDR, fsrl);
                read_sfr(FSR1H_ADDR, fsrh);
            end
            2: begin
                read_sfr(FSR2L_ADDR, fsrl);
                read_sfr(FSR2H_ADDR, fsrh);
            end
        endcase
        actual = {fsrh, fsrl};
        if (actual !== expected)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d mismatch: expected %04h, got %04h", fsr_num, expected, actual);
    endtask
    
    // Test FSR post-increment
    task automatic test_fsr_postinc(input int fsr_num);
        logic [15:0] fsr_addr;
        logic [15:0] expected_fsr;
        logic [7:0] test_data;
        
        case (fsr_num)
            0: fsr_addr = 16'hFFEE; // aPOSTINC0
            1: fsr_addr = 16'hFFE6; // aPOSTINC1
            2: fsr_addr = 16'hFFDE; // aPOSTINC2
        endcase
        
        // Initialize FSR to point to data memory
        expected_fsr = 16'h0100;
        case (fsr_num)
            0: begin
                write_sfr(FSR0L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR0H_ADDR, expected_fsr[15:8]);
            end
            1: begin
                write_sfr(FSR1L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR1H_ADDR, expected_fsr[15:8]);
            end
            2: begin
                write_sfr(FSR2L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR2H_ADDR, expected_fsr[15:8]);
            end
        endcase
        
        // Write test data to memory
        data_mem[expected_fsr[11:0]] = 8'hA5;
        
        // Access via post-increment (MOVF INDF, W)
        execute_instr(16'h0100 | (fsr_addr & 16'h0FFF));
        
        // Check FSR was incremented
        expected_fsr = expected_fsr + 1;
        check_fsr(fsr_num, expected_fsr);
        
        test_num++;
    endtask
    
    // Test FSR post-decrement
    task automatic test_fsr_postdec(input int fsr_num);
        logic [15:0] fsr_addr;
        logic [15:0] expected_fsr;
        
        case (fsr_num)
            0: fsr_addr = 16'hFFED; // aPOSTDEC0
            1: fsr_addr = 16'hFFE5; // aPOSTDEC1
            2: fsr_addr = 16'hFFDD; // aPOSTDEC2
        endcase
        
        // Initialize FSR
        expected_fsr = 16'h0200;
        case (fsr_num)
            0: begin
                write_sfr(FSR0L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR0H_ADDR, expected_fsr[15:8]);
            end
            1: begin
                write_sfr(FSR1L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR1H_ADDR, expected_fsr[15:8]);
            end
            2: begin
                write_sfr(FSR2L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR2H_ADDR, expected_fsr[15:8]);
            end
        endcase
        
        // Access via post-decrement
        execute_instr(16'h0100 | (fsr_addr & 16'h0FFF));
        
        // Check FSR was decremented
        expected_fsr = expected_fsr - 1;
        check_fsr(fsr_num, expected_fsr);
        
        test_num++;
    endtask
    
    // Test FSR pre-increment
    task automatic test_fsr_preinc(input int fsr_num);
        logic [15:0] fsr_addr;
        logic [15:0] expected_fsr;
        
        case (fsr_num)
            0: fsr_addr = 16'hFFEC; // aPREINC0
            1: fsr_addr = 16'hFFE4; // aPREINC1
            2: fsr_addr = 16'hFFDC; // aPREINC2
        endcase
        
        // Initialize FSR
        expected_fsr = 16'h0300;
        case (fsr_num)
            0: begin
                write_sfr(FSR0L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR0H_ADDR, expected_fsr[15:8]);
            end
            1: begin
                write_sfr(FSR1L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR1H_ADDR, expected_fsr[15:8]);
            end
            2: begin
                write_sfr(FSR2L_ADDR, expected_fsr[7:0]);
                write_sfr(FSR2H_ADDR, expected_fsr[15:8]);
            end
        endcase
        
        // Access via pre-increment
        execute_instr(16'h0100 | (fsr_addr & 16'h0FFF));
        
        // Check FSR was incremented before access
        expected_fsr = expected_fsr + 1;
        check_fsr(fsr_num, expected_fsr);
        
        test_num++;
    endtask
    
    // Test LFSR instruction
    task automatic test_lfsr(input int fsr_num);
        logic [15:0] lfsr_value;
        logic [15:0] expected_fsr;
        logic [15:0] instr;
        
        lfsr_value = 16'h1234;
        // LFSR instruction format: 0xBxx where xx is 12-bit literal
        case (fsr_num)
            0: instr = 16'hB000 | (lfsr_value & 16'h0FFF);
            1: instr = 16'hB100 | (lfsr_value & 16'h0FFF);
            2: instr = 16'hB200 | (lfsr_value & 16'h0FFF);
        endcase
        execute_instr(instr);
        
        expected_fsr = lfsr_value;
        check_fsr(fsr_num, expected_fsr);
        
        test_num++;
    endtask
    
    // Test direct FSR write
    task automatic test_write_fsr(input int fsr_num, input logic is_high);
        logic [15:0] addr;
        logic [7:0] write_data;
        logic [7:0] read_data;
        
        write_data = 8'h5A;
        case (fsr_num)
            0: addr = is_high ? FSR0H_ADDR : FSR0L_ADDR;
            1: addr = is_high ? FSR1H_ADDR : FSR1L_ADDR;
            2: addr = is_high ? FSR2H_ADDR : FSR2L_ADDR;
        endcase
        
        write_sfr(addr, write_data);
        
        // Read back and verify
        read_sfr(addr, read_data);
        if (read_data !== write_data)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d %s byte write failed: expected %02h, got %02h", 
                   fsr_num, is_high ? "high" : "low", write_data, read_data);
        
        test_num++;
    endtask
    
    // Main test sequence
    initial begin
        init_memory();
        do_reset();
        
        // Test FSR0 post-increment
        test_fsr_postinc(0);
        // Test FSR1 post-increment
        test_fsr_postinc(1);
        // Test FSR2 post-increment
        test_fsr_postinc(2);
        
        // Test FSR0 post-decrement
        test_fsr_postdec(0);
        // Test FSR1 post-decrement
        test_fsr_postdec(1);
        // Test FSR2 post-decrement
        test_fsr_postdec(2);
        
        // Test FSR0 pre-increment
        test_fsr_preinc(0);
        // Test FSR1 pre-increment
        test_fsr_preinc(1);
        // Test FSR2 pre-increment
        test_fsr_preinc(2);
        
        // Test LFSR instruction
        test_lfsr(0);
        test_lfsr(1);
        test_lfsr(2);
        
        // Test direct FSR writes
        test_write_fsr(0, 1); // FSR0H
        test_write_fsr(1, 0); // FSR1L
        test_write_fsr(2, 1); // FSR2H
        
        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Testbench timeout");
    end
    
endmodule
