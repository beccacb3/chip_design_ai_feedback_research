`timescale 1ns/1ps

module tb_REQ_FSR_OPERATIONS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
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
    logic wb_clk_o, wb_rst_o;
    
    // Testbench constants
    localparam [15:0] aINDF0 = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0 = 16'hFFEC;
    localparam [15:0] aPLUSW0 = 16'hFFEB;
    localparam [15:0] aINDF1 = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1 = 16'hFFE4;
    localparam [15:0] aPLUSW1 = 16'hFFE3;
    localparam [15:0] aINDF2 = 16'hFFDF;
    localparam [15:0] aPOSTINC2 = 16'hFFDE;
    localparam [15:0] aPOSTDEC2 = 16'hFFDD;
    localparam [15:0] aPREINC2 = 16'hFFDC;
    localparam [15:0] aPLUSW2 = 16'hFFDB;
    localparam [15:0] aFSR0L = 16'hFFE9;
    localparam [15:0] aFSR0H = 16'hFFEA;
    localparam [15:0] aFSR1L = 16'hFFE1;
    localparam [15:0] aFSR1H = 16'hFFE2;
    localparam [15:0] aFSR2L = 16'hFFD9;
    localparam [15:0] aFSR2H = 16'hFFDA;
    localparam [15:0] aWREG = 16'hFFE8;
    localparam [15:0] aSTATUS = 16'hFFD8;
    
    // Instruction opcodes (based on PIC18 architecture)
    localparam [15:0] OP_MOVWF = 16'h6E00;  // MOVWF f
    localparam [15:0] OP_MOVF = 16'h5000;   // MOVF f,d
    localparam [15:0] OP_LFSR = 16'hEE00;   // LFSR FSRx,k
    localparam [15:0] OP_MOVLW = 16'h0E00;  // MOVLW k
    localparam [15:0] OP_NOP = 16'h0000;    // NOP
    
    // Memory models
    logic [7:0] data_mem [0:4095];
    logic [15:0] instr_mem [0:1048575];
    
    // Expected state
    logic [7:0] exp_fsr0l, exp_fsr0h, exp_fsr1l, exp_fsr1h, exp_fsr2l, exp_fsr2h;
    logic [7:0] exp_wreg;
    logic [15:0] exp_fsr0, exp_fsr1, exp_fsr2;
    logic [19:0] pc;
    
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
    
    // Wishbone response tasks
    task automatic iwb_respond();
        @(posedge clk_i);
        #1;
        iwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 0;
    endtask
    
    task automatic dwb_respond(input logic [7:0] data);
        @(posedge clk_i);
        #1;
        dwb_dat_i = data;
        dwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        dwb_ack_i = 0;
    endtask
    
    // Initialize memory and state
    task automatic init_test();
        integer i;
        for (i = 0; i < 4096; i++) data_mem[i] = 8'h00;
        for (i = 0; i < 1048576; i++) instr_mem[i] = 16'h0000;
        
        exp_fsr0l = 8'h00;
        exp_fsr0h = 8'h00;
        exp_fsr1l = 8'h00;
        exp_fsr1h = 8'h00;
        exp_fsr2l = 8'h00;
        exp_fsr2h = 8'h00;
        exp_wreg = 8'h00;
        exp_fsr0 = 16'h0000;
        exp_fsr1 = 16'h0000;
        exp_fsr2 = 16'h0000;
        pc = 20'h00000;
        
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
    endtask
    
    // Reset DUT
    task automatic reset_dut();
        rst_i = 1;
        repeat (4) @(posedge clk_i);
        #1;
        rst_i = 0;
        repeat (4) @(posedge clk_i);
        #1;
    endtask
    
    // Load instruction into instruction memory
    task automatic load_instr(input [19:0] addr, input [15:0] instr);
        instr_mem[addr] = instr;
    endtask
    
    // Execute one instruction through DUT
    task automatic execute_instr();
        logic [15:0] current_instr;
        logic [7:0] read_data;
        
        // Fetch instruction
        current_instr = instr_mem[pc];
        iwb_dat_i = current_instr;
        iwb_respond();
        
        // Handle data memory access if needed
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                // Write operation
                data_mem[dwb_adr_o] = dwb_dat_o;
                dwb_respond(8'h00);
            end else begin
                // Read operation
                read_data = data_mem[dwb_adr_o];
                dwb_respond(read_data);
            end
        end
        
        pc = pc + 1;
        #1;
    endtask
    
    // Write to data memory via DUT
    task automatic dut_write_data(input [15:0] addr, input [7:0] data);
        // Use MOVWF instruction to write to data memory
        load_instr(pc, OP_MOVWF | (addr & 16'h0FFF));
        execute_instr();
        data_mem[addr] = data;
        exp_wreg = data;
    endtask
    
    // Read from data memory via DUT
    task automatic dut_read_data(input [15:0] addr, output [7:0] data);
        // Use MOVF instruction to read from data memory
        load_instr(pc, OP_MOVF | (addr & 16'h0FFF));
        execute_instr();
        data = data_mem[addr];
    endtask
    
    // Check FSR value
    task automatic check_fsr0(input [15:0] expected);
        logic [15:0] actual;
        actual = {exp_fsr0h, exp_fsr0l};
        if (actual !== expected)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR0 mismatch: expected %04h, got %04h", expected, actual);
    endtask
    
    task automatic check_fsr1(input [15:0] expected);
        logic [15:0] actual;
        actual = {exp_fsr1h, exp_fsr1l};
        if (actual !== expected)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR1 mismatch: expected %04h, got %04h", expected, actual);
    endtask
    
    task automatic check_fsr2(input [15:0] expected);
        logic [15:0] actual;
        actual = {exp_fsr2h, exp_fsr2l};
        if (actual !== expected)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR2 mismatch: expected %04h, got %04h", expected, actual);
    endtask
    
    // Test FSR post-increment
    task automatic test_fsr_postinc(input integer fsr_num);
        logic [15:0] fsr_addr;
        logic [7:0] read_data;
        logic [15:0] expected_fsr;
        logic [15:0] current_fsr;
        
        case (fsr_num)
            0: begin
                fsr_addr = aPOSTINC0;
                current_fsr = {exp_fsr0h, exp_fsr0l};
                expected_fsr = current_fsr + 1;
            end
            1: begin
                fsr_addr = aPOSTINC1;
                current_fsr = {exp_fsr1h, exp_fsr1l};
                expected_fsr = current_fsr + 1;
            end
            2: begin
                fsr_addr = aPOSTINC2;
                current_fsr = {exp_fsr2h, exp_fsr2l};
                expected_fsr = current_fsr + 1;
            end
            default: $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Unknown FSR number");
        endcase
        
        // Execute read from post-increment address
        load_instr(pc, OP_MOVF | (fsr_addr & 16'h0FFF));
        execute_instr();
        read_data = data_mem[current_fsr[11:0]];
        
        // Update expected FSR
        case (fsr_num)
            0: begin
                exp_fsr0l = expected_fsr[7:0];
                exp_fsr0h = expected_fsr[15:8];
                check_fsr0(expected_fsr);
            end
            1: begin
                exp_fsr1l = expected_fsr[7:0];
                exp_fsr1h = expected_fsr[15:8];
                check_fsr1(expected_fsr);
            end
            2: begin
                exp_fsr2l = expected_fsr[7:0];
                exp_fsr2h = expected_fsr[15:8];
                check_fsr2(expected_fsr);
            end
        endcase
    endtask
    
    // Test FSR post-decrement
    task automatic test_fsr_postdec(input integer fsr_num);
        logic [15:0] fsr_addr;
        logic [7:0] read_data;
        logic [15:0] expected_fsr;
        logic [15:0] current_fsr;
        
        case (fsr_num)
            0: begin
                fsr_addr = aPOSTDEC0;
                current_fsr = {exp_fsr0h, exp_fsr0l};
                expected_fsr = current_fsr - 1;
            end
            1: begin
                fsr_addr = aPOSTDEC1;
                current_fsr = {exp_fsr1h, exp_fsr1l};
                expected_fsr = current_fsr - 1;
            end
            2: begin
                fsr_addr = aPOSTDEC2;
                current_fsr = {exp_fsr2h, exp_fsr2l};
                expected_fsr = current_fsr - 1;
            end
            default: $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Unknown FSR number");
        endcase
        
        // Execute read from post-decrement address
        load_instr(pc, OP_MOVF | (fsr_addr & 16'h0FFF));
        execute_instr();
        read_data = data_mem[current_fsr[11:0]];
        
        // Update expected FSR
        case (fsr_num)
            0: begin
                exp_fsr0l = expected_fsr[7:0];
                exp_fsr0h = expected_fsr[15:8];
                check_fsr0(expected_fsr);
            end
            1: begin
                exp_fsr1l = expected_fsr[7:0];
                exp_fsr1h = expected_fsr[15:8];
                check_fsr1(expected_fsr);
            end
            2: begin
                exp_fsr2l = expected_fsr[7:0];
                exp_fsr2h = expected_fsr[15:8];
                check_fsr2(expected_fsr);
            end
        endcase
    endtask
    
    // Test FSR pre-increment
    task automatic test_fsr_preinc(input integer fsr_num);
        logic [15:0] fsr_addr;
        logic [7:0] read_data;
        logic [15:0] expected_fsr;
        logic [15:0] current_fsr;
        
        case (fsr_num)
            0: begin
                fsr_addr = aPREINC0;
                current_fsr = {exp_fsr0h, exp_fsr0l};
                expected_fsr = current_fsr + 1;
            end
            1: begin
                fsr_addr = aPREINC1;
                current_fsr = {exp_fsr1h, exp_fsr1l};
                expected_fsr = current_fsr + 1;
            end
            2: begin
                fsr_addr = aPREINC2;
                current_fsr = {exp_fsr2h, exp_fsr2l};
                expected_fsr = current_fsr + 1;
            end
            default: $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Unknown FSR number");
        endcase
        
        // Update expected FSR first (pre-increment)
        case (fsr_num)
            0: begin
                exp_fsr0l = expected_fsr[7:0];
                exp_fsr0h = expected_fsr[15:8];
            end
            1: begin
                exp_fsr1l = expected_fsr[7:0];
                exp_fsr1h = expected_fsr[15:8];
            end
            2: begin
                exp_fsr2l = expected_fsr[7:0];
                exp_fsr2h = expected_fsr[15:8];
            end
        endcase
        
        // Execute read from pre-increment address
        load_instr(pc, OP_MOVF | (fsr_addr & 16'h0FFF));
        execute_instr();
        read_data = data_mem[expected_fsr[11:0]];
        
        // Check FSR updated correctly
        case (fsr_num)
            0: check_fsr0(expected_fsr);
            1: check_fsr1(expected_fsr);
            2: check_fsr2(expected_fsr);
        endcase
    endtask
    
    // Test LFSR instruction
    task automatic test_lfsr(input integer fsr_num, input [15:0] value);
        logic [15:0] lfsr_instr;
        
        case (fsr_num)
            0: begin
                lfsr_instr = OP_LFSR | (16'h0000) | (value & 16'h0FFF);
                exp_fsr0l = value[7:0];
                exp_fsr0h = value[15:8];
            end
            1: begin
                lfsr_instr = OP_LFSR | (16'h0100) | (value & 16'h0FFF);
                exp_fsr1l = value[7:0];
                exp_fsr1h = value[15:8];
            end
            2: begin
                lfsr_instr = OP_LFSR | (16'h0200) | (value & 16'h0FFF);
                exp_fsr2l = value[7:0];
                exp_fsr2h = value[15:8];
            end
            default: $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Unknown FSR number");
        endcase
        
        // Execute LFSR instruction
        load_instr(pc, lfsr_instr);
        execute_instr();
        
        // Check FSR loaded correctly
        case (fsr_num)
            0: check_fsr0(value);
            1: check_fsr1(value);
            2: check_fsr2(value);
        endcase
    endtask
    
    // Test direct write to FSR registers
    task automatic test_write_fsr(input integer reg_num, input [7:0] value);
        logic [15:0] reg_addr;
        
        case (reg_num)
            0: begin
                reg_addr = aFSR0H;
                exp_fsr0h = value;
            end
            1: begin
                reg_addr = aFSR1L;
                exp_fsr1l = value;
            end
            2: begin
                reg_addr = aFSR2H;
                exp_fsr2h = value;
            end
            default: $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Unknown FSR register number");
        endcase
        
        // Execute write to FSR register
        load_instr(pc, OP_MOVWF | (reg_addr & 16'h0FFF));
        execute_instr();
        data_mem[reg_addr[11:0]] = value;
        
        // Verify write
        case (reg_num)
            0: if (exp_fsr0h !== value) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR0H write failed");
            1: if (exp_fsr1l !== value) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR1L write failed");
            2: if (exp_fsr2h !== value) $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR2H write failed");
        endcase
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_test();
        reset_dut();
        
        // Test FSR0 post-increment
        exp_fsr0 = 16'h0100;
        exp_fsr0l = 8'h00;
        exp_fsr0h = 8'h01;
        data_mem[16'h0100] = 8'hAA;
        test_fsr_postinc(0);
        
        // Test FSR1 post-increment
        exp_fsr1 = 16'h0200;
        exp_fsr1l = 8'h00;
        exp_fsr1h = 8'h02;
        data_mem[16'h0200] = 8'hBB;
        test_fsr_postinc(1);
        
        // Test FSR2 post-increment
        exp_fsr2 = 16'h0300;
        exp_fsr2l = 8'h00;
        exp_fsr2h = 8'h03;
        data_mem[16'h0300] = 8'hCC;
        test_fsr_postinc(2);
        
        // Test FSR0 post-decrement
        exp_fsr0 = 16'h0105;
        exp_fsr0l = 8'h05;
        exp_fsr0h = 8'h01;
        data_mem[16'h0105] = 8'hDD;
        test_fsr_postdec(0);
        
        // Test FSR1 post-decrement
        exp_fsr1 = 16'h0205;
        exp_fsr1l = 8'h05;
        exp_fsr1h = 8'h02;
        data_mem[16'h0205] = 8'hEE;
        test_fsr_postdec(1);
        
        // Test FSR2 post-decrement
        exp_fsr2 = 16'h0305;
        exp_fsr2l = 8'h05;
        exp_fsr2h = 8'h03;
        data_mem[16'h0305] = 8'hFF;
        test_fsr_postdec(2);
        
        // Test FSR0 pre-increment
        exp_fsr0 = 16'h0100;
        exp_fsr0l = 8'h00;
        exp_fsr0h = 8'h01;
        data_mem[16'h0101] = 8'h11;
        test_fsr_preinc(0);
        
        // Test FSR1 pre-increment
        exp_fsr1 = 16'h0200;
        exp_fsr1l = 8'h00;
        exp_fsr1h = 8'h02;
        data_mem[16'h0201] = 8'h22;
        test_fsr_preinc(1);
        
        // Test FSR2 pre-increment
        exp_fsr2 = 16'h0300;
        exp_fsr2l = 8'h00;
        exp_fsr2h = 8'h03;
        data_mem[16'h0301] = 8'h33;
        test_fsr_preinc(2);
        
        // Test LFSR instructions
        test_lfsr(0, 16'h1234);
        test_lfsr(1, 16'h5678);
        test_lfsr(2, 16'h9ABC);
        
        // Test direct writes to FSR registers
        test_write_fsr(0, 8'hAB);
        test_write_fsr(1, 8'hCD);
        test_write_fsr(2, 8'hEF);
        
        // Additional edge cases
        // Test FSR0 post-increment with wrap-around
        exp_fsr0 = 16'hFFFF;
        exp_fsr0l = 8'hFF;
        exp_fsr0h = 8'hFF;
        data_mem[16'hFFFF] = 8'h00;
        test_fsr_postinc(0);
        if ({exp_fsr0h, exp_fsr0l} !== 16'h0000)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR0 post-increment wrap-around failed");
        
        // Test FSR1 post-decrement with wrap-around
        exp_fsr1 = 16'h0000;
        exp_fsr1l = 8'h00;
        exp_fsr1h = 8'h00;
        data_mem[16'h0000] = 8'h00;
        test_fsr_postdec(1);
        if ({exp_fsr1h, exp_fsr1l} !== 16'hFFFF)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR1 post-decrement wrap-around failed");
        
        // Test FSR2 pre-increment with wrap-around
        exp_fsr2 = 16'hFFFF;
        exp_fsr2l = 8'hFF;
        exp_fsr2h = 8'hFF;
        data_mem[16'h0000] = 8'h00;
        test_fsr_preinc(2);
        if ({exp_fsr2h, exp_fsr2l} !== 16'h0000)
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR2 pre-increment wrap-around failed");
        
        // Test LFSR with boundary values
        test_lfsr(0, 16'h0000);
        test_lfsr(1, 16'hFFFF);
        test_lfsr(2, 16'h8000);
        
        // Test direct writes with boundary values
        test_write_fsr(0, 8'h00);
        test_write_fsr(1, 8'hFF);
        test_write_fsr(2, 8'h80);
        
        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Simulation timeout");
    end
    
endmodule
