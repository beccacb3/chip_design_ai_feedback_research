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
    
    // Instruction opcodes (simplified for testbench)
    localparam [15:0] OP_LFSR_FSR0 = 16'hB000; // LFSR FSR0
    localparam [15:0] OP_LFSR_FSR1 = 16'hB100; // LFSR FSR1
    localparam [15:0] OP_LFSR_FSR2 = 16'hB200; // LFSR FSR2
    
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
        @(negedge clk_i);
    endtask
    
    // Initialize memory
    task automatic init_memory();
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
        for (int i = 0; i < 1048576; i++) instr_mem[i] = 16'h0000;
    endtask
    
    // Wait for instruction fetch
    task automatic wait_fetch();
        // Wait for strobe
        while (!iwb_stb_o) @(negedge clk_i);
        // Provide instruction
        iwb_dat_i = instr_mem[iwb_adr_o];
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
        @(negedge clk_i);
    endtask
    
    // Wait for data access
    task automatic wait_data_access();
        while (!dwb_stb_o) @(negedge clk_i);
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
        @(negedge clk_i);
    endtask
    
    // Execute instruction
    task automatic execute_instr(input [15:0] instr);
        instr_mem[0] = instr;
        wait_fetch();
        // Check for data accesses
        for (int i = 0; i < 4; i++) begin
            if (dwb_stb_o) wait_data_access();
            else @(negedge clk_i);
        end
    endtask
    
    // Write to SFR
    task automatic write_sfr(input [15:0] addr, input [7:0] data);
        // Use MOVWF instruction (simplified)
        execute_instr(16'h0080 | (addr & 16'h0FFF));
        // The actual write happens through data bus
        // Wait for data write
        for (int i = 0; i < 4; i++) begin
            if (dwb_stb_o && dwb_we_o) begin
                data_mem[dwb_adr_o] = dwb_dat_o;
                dwb_ack_i = 1;
                @(negedge clk_i);
                dwb_ack_i = 0;
            end
            @(negedge clk_i);
        end
    endtask
    
    // Read SFR
    task automatic read_sfr(input [15:0] addr, output [7:0] data);
        // Use MOVF instruction (simplified)
        execute_instr(16'h0100 | (addr & 16'h0FFF));
        // Wait for data read
        for (int i = 0; i < 4; i++) begin
            if (dwb_stb_o && !dwb_we_o) begin
                data = data_mem[dwb_adr_o];
                dwb_ack_i = 1;
                @(negedge clk_i);
                dwb_ack_i = 0;
            end
            @(negedge clk_i);
        end
    endtask
    
    // Check FSR value
    task automatic check_fsr(input int fsr_num, input [15:0] expected);
        logic [7:0] fsrl, fsrh;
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
        if ({fsrh, fsrl} !== expected)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d mismatch: expected %04h, got %04h", fsr_num, expected, {fsrh, fsrl});
    endtask
    
    // Test FSR post-increment
    task automatic test_fsr_postinc(input int fsr_num);
        logic [15:0] fsr_addr;
        logic [7:0] test_data;
        logic [15:0] expected_fsr;
        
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
        data_mem[expected_fsr] = 8'hA5;
        
        // Access via post-increment
        execute_instr(16'h0000 | (fsr_addr & 16'h0FFF)); // MOVF INDF, W
        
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
        execute_instr(16'h0000 | (fsr_addr & 16'h0FFF));
        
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
        execute_instr(16'h0000 | (fsr_addr & 16'h0FFF));
        
        // Check FSR was incremented before access
        expected_fsr = expected_fsr + 1;
        check_fsr(fsr_num, expected_fsr);
        
        test_num++;
    endtask
    
    // Test LFSR instruction
    task automatic test_lfsr(input int fsr_num);
        logic [15:0] lfsr_value;
        logic [15:0] expected_fsr;
        
        lfsr_value = 16'h1234;
        case (fsr_num)
            0: execute_instr(OP_LFSR_FSR0 | (lfsr_value & 16'h0FFF));
            1: execute_instr(OP_LFSR_FSR1 | (lfsr_value & 16'h0FFF));
            2: execute_instr(OP_LFSR_FSR2 | (lfsr_value & 16'h0FFF));
        endcase
        
        expected_fsr = lfsr_value;
        check_fsr(fsr_num, expected_fsr);
        
        test_num++;
    endtask
    
    // Test direct FSR write
    task automatic test_write_fsr(input int fsr_num, input logic is_high);
        logic [15:0] addr;
        logic [7:0] write_data;
        logic [15:0] expected_fsr;
        
        write_data = 8'h5A;
        case (fsr_num)
            0: addr = is_high ? FSR0H_ADDR : FSR0L_ADDR;
            1: addr = is_high ? FSR1H_ADDR : FSR1L_ADDR;
            2: addr = is_high ? FSR2H_ADDR : FSR2L_ADDR;
        endcase
        
        write_sfr(addr, write_data);
        
        // Read back and verify
        case (fsr_num)
            0: begin
                if (is_high) begin
                    read_sfr(FSR0H_ADDR, expected_fsr[15:8]);
                    read_sfr(FSR0L_ADDR, expected_fsr[7:0]);
                end else begin
                    read_sfr(FSR0L_ADDR, expected_fsr[7:0]);
                    read_sfr(FSR0H_ADDR, expected_fsr[15:8]);
                end
            end
            1: begin
                if (is_high) begin
                    read_sfr(FSR1H_ADDR, expected_fsr[15:8]);
                    read_sfr(FSR1L_ADDR, expected_fsr[7:0]);
                end else begin
                    read_sfr(FSR1L_ADDR, expected_fsr[7:0]);
                    read_sfr(FSR1H_ADDR, expected_fsr[15:8]);
                end
            end
            2: begin
                if (is_high) begin
                    read_sfr(FSR2H_ADDR, expected_fsr[15:8]);
                    read_sfr(FSR2L_ADDR, expected_fsr[7:0]);
                end else begin
                    read_sfr(FSR2L_ADDR, expected_fsr[7:0]);
                    read_sfr(FSR2H_ADDR, expected_fsr[15:8]);
                end
            end
        endcase
        
        if (is_high) begin
            if (expected_fsr[15:8] !== write_data)
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d high byte write failed", fsr_num);
        end else begin
            if (expected_fsr[7:0] !== write_data)
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d low byte write failed", fsr_num);
        end
        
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
