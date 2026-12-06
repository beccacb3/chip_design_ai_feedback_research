`timescale 1ns/1ps

module tb_REQ_MULTIPLY;
    // DUT signals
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
    
    // Testbench local constants
    localparam PRODH_ADDR = 16'hFFF4;
    localparam PRODL_ADDR = 16'hFFF3;
    localparam WREG_ADDR = 16'hFFE8;
    localparam FSR0L_ADDR = 16'hFFE9;
    localparam FSR0H_ADDR = 16'hFFEA;
    localparam INDF0_ADDR = 16'hFFEF;
    
    // Testbench control
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:4095];
    logic [7:0] expected_prodl, expected_prodh;
    logic [7:0] wreg_val;
    logic [7:0] freg_val;
    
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
    
    // Memory interface simulation with proper handshaking
    always @(posedge clk_i) begin
        // Instruction bus
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= instruction_mem[iwb_adr_o[7:0]];
            iwb_ack_i <= 1;
        end else if (iwb_stb_o && iwb_we_o) begin
            instruction_mem[iwb_adr_o[7:0]] <= iwb_dat_o;
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
        
        // Data bus
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_ack_i <= 1;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
                dwb_ack_i <= 1;
            end
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Helper task: reset DUT
    task reset_dut();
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
    endtask
    
    // Helper task: load instruction and execute
    task execute_instruction(input [15:0] instr);
        instruction_mem[0] = instr;
        // Wait for instruction fetch and execution
        repeat (20) @(posedge clk_i);
    endtask
    
    // Helper task: write to SFR through DUT
    task write_sfr(input [15:0] addr, input [7:0] data);
        // Use MOVWF instruction (opcode 0x0080 | addr)
        // First load WREG with data
        instruction_mem[0] = 16'h0080 | addr; // MOVWF addr
        // Set WREG value through data memory
        data_mem[WREG_ADDR] = data;
        execute_instruction(16'h0080 | addr);
    endtask
    
    // Helper task: read SFR through DUT
    task read_sfr(input [15:0] addr, output [7:0] data);
        // Use MOVF instruction to read SFR into WREG
        // Then read WREG
        instruction_mem[0] = 16'h0100 | addr; // MOVF addr, W
        execute_instruction(16'h0100 | addr);
        data = data_mem[WREG_ADDR];
    endtask
    
    // Helper task: setup multiply operands
    task setup_multiply(input [7:0] a, input [7:0] b);
        // Store operand b in file register
        data_mem[16'h0100] = b;
        // Set WREG to operand a
        data_mem[WREG_ADDR] = a;
        // Set FSR0 to point to file register
        data_mem[FSR0L_ADDR] = 8'h00;
        data_mem[FSR0H_ADDR] = 8'h01;
    endtask
    
    // Test: multiply_operation
    task test_multiply_operation();
        logic [7:0] a, b;
        logic [15:0] product;
        
        // Test with random values
        a = 8'h25;
        b = 8'h13;
        product = a * b;
        
        setup_multiply(a, b);
        
        // Execute MULWF instruction (opcode 0x0200 | addr)
        execute_instruction(16'h0200 | 16'h0100);
        
        // Check PRODH and PRODL
        read_sfr(PRODH_ADDR, expected_prodh);
        read_sfr(PRODL_ADDR, expected_prodl);
        
        if (expected_prodh !== product[15:8]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: PRODH mismatch. Expected %02h, got %02h", product[15:8], expected_prodh);
        end
        if (expected_prodl !== product[7:0]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_operation: PRODL mismatch. Expected %02h, got %02h", product[7:0], expected_prodl);
        end
    endtask
    
    // Test: write_prodh
    task test_write_prodh();
        logic [7:0] test_val;
        
        test_val = 8'hAB;
        write_sfr(PRODH_ADDR, test_val);
        
        read_sfr(PRODH_ADDR, expected_prodh);
        if (expected_prodh !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodh: Direct write failed. Expected %02h, got %02h", test_val, expected_prodh);
        end
    endtask
    
    // Test: write_prodl
    task test_write_prodl();
        logic [7:0] test_val;
        
        test_val = 8'hCD;
        write_sfr(PRODL_ADDR, test_val);
        
        read_sfr(PRODL_ADDR, expected_prodl);
        if (expected_prodl !== test_val) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] write_prodl: Direct write failed. Expected %02h, got %02h", test_val, expected_prodl);
        end
    endtask
    
    // Test: multiply_zero_operand
    task test_multiply_zero_operand();
        logic [7:0] a, b;
        logic [15:0] product;
        
        // Test with zero operand
        a = 8'h00;
        b = 8'h45;
        product = a * b;
        
        setup_multiply(a, b);
        
        execute_instruction(16'h0200 | 16'h0100);
        
        read_sfr(PRODH_ADDR, expected_prodh);
        read_sfr(PRODL_ADDR, expected_prodl);
        
        if (expected_prodh !== product[15:8]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_zero_operand: PRODH mismatch. Expected %02h, got %02h", product[15:8], expected_prodh);
        end
        if (expected_prodl !== product[7:0]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_zero_operand: PRODL mismatch. Expected %02h, got %02h", product[7:0], expected_prodl);
        end
    endtask
    
    // Test: multiply_nonzero_operands
    task test_multiply_nonzero_operands();
        logic [7:0] a, b;
        logic [15:0] product;
        
        // Test with both operands non-zero
        a = 8'h12;
        b = 8'h34;
        product = a * b;
        
        setup_multiply(a, b);
        
        execute_instruction(16'h0200 | 16'h0100);
        
        read_sfr(PRODH_ADDR, expected_prodh);
        read_sfr(PRODL_ADDR, expected_prodl);
        
        if (expected_prodh !== product[15:8]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_nonzero_operands: PRODH mismatch. Expected %02h, got %02h", product[15:8], expected_prodh);
        end
        if (expected_prodl !== product[7:0]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_nonzero_operands: PRODL mismatch. Expected %02h, got %02h", product[7:0], expected_prodl);
        end
    endtask
    
    // Test: multiply_maximum_operands
    task test_multiply_maximum_operands();
        logic [7:0] a, b;
        logic [15:0] product;
        
        // Test with maximum values
        a = 8'hFF;
        b = 8'hFF;
        product = a * b;
        
        setup_multiply(a, b);
        
        execute_instruction(16'h0200 | 16'h0100);
        
        read_sfr(PRODH_ADDR, expected_prodh);
        read_sfr(PRODL_ADDR, expected_prodl);
        
        if (expected_prodh !== product[15:8]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_maximum_operands: PRODH mismatch. Expected %02h, got %02h", product[15:8], expected_prodh);
        end
        if (expected_prodl !== product[7:0]) begin
            $fatal(1, "FAIL: [REQ_MULTIPLY] multiply_maximum_operands: PRODL mismatch. Expected %02h, got %02h", product[7:0], expected_prodl);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 256; i++) instruction_mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
        
        // Initialize signals
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        
        // Reset DUT
        reset_dut();
        
        // Run tests
        test_multiply_operation();
        test_write_prodh();
        test_write_prodl();
        test_multiply_zero_operand();
        test_multiply_nonzero_operands();
        test_multiply_maximum_operands();
        
        // All tests passed
        $display("PASS: [REQ_MULTIPLY]");
        $finish;
    end
    
endmodule
