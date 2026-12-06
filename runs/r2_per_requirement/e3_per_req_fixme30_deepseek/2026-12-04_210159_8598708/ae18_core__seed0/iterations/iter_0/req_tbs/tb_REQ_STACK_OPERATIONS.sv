`timescale 1ns/1ps

module tb_REQ_STACK_OPERATIONS;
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
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:4095];
    logic [15:0] expected_tos;
    logic [7:0] expected_stkptr;
    logic expected_overflow, expected_underflow;
    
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
    always #5 clk_i = ~clk_i;
    
    // Wishbone instruction bus handling
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            if (iwb_we_o) begin
                // Write to instruction memory
                instruction_mem[iwb_adr_o] = iwb_dat_o;
            end else begin
                // Read from instruction memory
                iwb_dat_i = instruction_mem[iwb_adr_o];
            end
            iwb_ack_i = 1;
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Wishbone data bus handling
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_ack_i) begin
            if (dwb_we_o) begin
                // Write to data memory
                data_mem[dwb_adr_o] = dwb_dat_o;
            end else begin
                // Read from data memory
                dwb_dat_i = data_mem[dwb_adr_o];
            end
            dwb_ack_i = 1;
        end else begin
            dwb_ack_i = 0;
        end
    end
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            repeat (4) @(posedge clk_i);
            rst_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task to load instruction
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        begin
            instruction_mem[addr] = instr;
        end
    endtask
    
    // Task to write data memory
    task write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        begin
            data_mem[addr] = data;
        end
    endtask
    
    // Task to read data memory
    task read_data_mem(input [DSIZ-1:0] addr, output [7:0] data);
        begin
            data = data_mem[addr];
        end
    endtask
    
    // Task to execute N instructions
    task execute_instructions(input int count);
        begin
            repeat (count) @(posedge clk_i);
        end
    endtask
    
    // Task to check STKPTR value
    task check_stkptr(input [7:0] expected);
        logic [7:0] actual;
        begin
            read_data_mem(16'hFFFC, actual);
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR mismatch: expected %02h, got %02h", expected, actual);
            end
        end
    endtask
    
    // Task to check TOS value
    task check_tos(input [15:0] expected);
        logic [7:0] tosl, tosh, tosu;
        logic [15:0] actual;
        begin
            read_data_mem(16'hFFFD, tosl);
            read_data_mem(16'hFFFE, tosh);
            read_data_mem(16'hFFFF, tosu);
            actual = {tosu, tosh, tosl};
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch: expected %06h, got %06h", expected, actual);
            end
        end
    endtask
    
    // Task to check overflow flag
    task check_overflow(input logic expected);
        logic [7:0] status;
        begin
            read_data_mem(16'hFFD8, status);
            if (status[4] !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Overflow flag mismatch: expected %0b, got %0b", expected, status[4]);
            end
        end
    endtask
    
    // Task to check underflow flag
    task check_underflow(input logic expected);
        logic [7:0] status;
        begin
            read_data_mem(16'hFFD8, status);
            if (status[5] !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Underflow flag mismatch: expected %0b, got %0b", expected, status[5]);
            end
        end
    endtask
    
    // Test: stack_push
    task test_stack_push();
        begin
            $display("Testing stack_push...");
            reset_dut();
            
            // Initialize stack pointer to 0
            write_data_mem(16'hFFFC, 8'h00);
            
            // Load CALL instruction (opcode 0x2000 with address)
            load_instruction(20'h00000, 16'h2000); // CALL to address 0x100
            load_instruction(20'h00001, 16'h0000); // NOP
            load_instruction(20'h00100, 16'h0000); // NOP at target
            
            // Execute CALL
            execute_instructions(3);
            
            // Check stack pointer incremented to 1
            check_stkptr(8'h01);
            
            // Check TOS contains return address (next instruction after CALL)
            check_tos(16'h00002);
            
            $display("stack_push test passed");
        end
    endtask
    
    // Test: stack_pop
    task test_stack_pop();
        begin
            $display("Testing stack_pop...");
            reset_dut();
            
            // Initialize stack pointer to 1 with TOS value
            write_data_mem(16'hFFFC, 8'h01);
            write_data_mem(16'hFFFD, 8'h34);
            write_data_mem(16'hFFFE, 8'h12);
            write_data_mem(16'hFFFF, 8'h00);
            
            // Load RETURN instruction (opcode 0x1000)
            load_instruction(20'h00000, 16'h1000); // RETURN
            load_instruction(20'h00001, 16'h0000); // NOP
            
            // Execute RETURN
            execute_instructions(2);
            
            // Check stack pointer decremented to 0
            check_stkptr(8'h00);
            
            $display("stack_pop test passed");
        end
    endtask
    
    // Test: stack_write_stkptr
    task test_stack_write_stkptr();
        begin
            $display("Testing stack_write_stkptr...");
            reset_dut();
            
            // Write STKPTR directly via MOVWF instruction
            // MOVWF STKPTR (0x00FC)
            load_instruction(20'h00000, 16'h00FC); // MOVWF STKPTR
            load_instruction(20'h00001, 16'h0000); // NOP
            
            // Set WREG to 0x05
            write_data_mem(16'hFFE8, 8'h05);
            
            // Execute MOVWF
            execute_instructions(2);
            
            // Check STKPTR is 0x05
            check_stkptr(8'h05);
            
            $display("stack_write_stkptr test passed");
        end
    endtask
    
    // Test: stack_write_tos
    task test_stack_write_tos();
        begin
            $display("Testing stack_write_tos...");
            reset_dut();
            
            // Write TOS directly via MOVWF instructions
            // MOVWF TOSL (0x00FD), MOVWF TOSH (0x00FE), MOVWF TOSU (0x00FF)
            load_instruction(20'h00000, 16'h00FD); // MOVWF TOSL
            load_instruction(20'h00001, 16'h00FE); // MOVWF TOSH
            load_instruction(20'h00002, 16'h00FF); // MOVWF TOSU
            load_instruction(20'h00003, 16'h0000); // NOP
            
            // Set WREG to 0xAB
            write_data_mem(16'hFFE8, 8'hAB);
            
            // Execute MOVWF TOSL
            execute_instructions(1);
            
            // Check TOSL
            check_tos(16'h00AB);
            
            // Set WREG to 0xCD
            write_data_mem(16'hFFE8, 8'hCD);
            
            // Execute MOVWF TOSH
            execute_instructions(1);
            
            // Check TOSH
            check_tos(16'hCDAB);
            
            // Set WREG to 0xEF
            write_data_mem(16'hFFE8, 8'hEF);
            
            // Execute MOVWF TOSU
            execute_instructions(1);
            
            // Check TOSU
            check_tos(16'hEFCDAB);
            
            $display("stack_write_tos test passed");
        end
    endtask
    
    // Test: stack_overflow
    task test_stack_overflow();
        begin
            $display("Testing stack_overflow...");
            reset_dut();
            
            // Set stack pointer to max (0xFF)
            write_data_mem(16'hFFFC, 8'hFF);
            
            // Load CALL instruction
            load_instruction(20'h00000, 16'h2000); // CALL to address 0x100
            load_instruction(20'h00001, 16'h0000); // NOP
            load_instruction(20'h00100, 16'h0000); // NOP at target
            
            // Execute CALL
            execute_instructions(3);
            
            // Check overflow flag set
            check_overflow(1);
            
            // Check stack pointer still at max
            check_stkptr(8'hFF);
            
            $display("stack_overflow test passed");
        end
    endtask
    
    // Test: stack_underflow
    task test_stack_underflow();
        begin
            $display("Testing stack_underflow...");
            reset_dut();
            
            // Set stack pointer to 0
            write_data_mem(16'hFFFC, 8'h00);
            
            // Load RETURN instruction
            load_instruction(20'h00000, 16'h1000); // RETURN
            load_instruction(20'h00001, 16'h0000); // NOP
            
            // Execute RETURN
            execute_instructions(2);
            
            // Check underflow flag set
            check_underflow(1);
            
            // Check stack pointer still at 0
            check_stkptr(8'h00);
            
            $display("stack_underflow test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk_i = 0;
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        
        // Initialize memory
        for (int i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
        end
        for (int i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
        
        // Run all tests
        test_stack_push();
        test_stack_pop();
        test_stack_write_stkptr();
        test_stack_write_tos();
        test_stack_overflow();
        test_stack_underflow();
        
        $display("PASS: [REQ_STACK_OPERATIONS]");
        $finish;
    end
    
endmodule
