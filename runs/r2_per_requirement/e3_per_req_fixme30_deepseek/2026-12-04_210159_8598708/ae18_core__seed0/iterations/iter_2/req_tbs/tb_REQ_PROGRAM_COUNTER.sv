`timescale 1ns/1ps

module tb_REQ_PROGRAM_COUNTER;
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
    
    // Testbench signals
    logic [ISIZ-1:0] expected_pc;
    logic [15:0] instruction;
    logic [7:0] data_mem [0:255];
    logic [15:0] instr_mem [0:1023];
    int test_num;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_ack_i = 0;
            dwb_ack_i = 0;
            iwb_dat_i = 16'h0000;
            dwb_dat_i = 8'h00;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to fetch instruction
    task fetch_instruction;
        begin
            @(posedge clk_i);
            #1;
            if (iwb_stb_o) begin
                iwb_ack_i = 1;
                iwb_dat_i = instr_mem[iwb_adr_o];
                @(posedge clk_i);
                #1;
                iwb_ack_i = 0;
            end
        end
    endtask
    
    // Task to execute one instruction
    task execute_instruction;
        begin
            fetch_instruction;
            // Wait for execution to complete
            repeat(4) @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to check PC
    task check_pc;
        input [ISIZ-1:0] expected;
        input [255:0] reason;
        begin
            if (iwb_adr_o !== expected) begin
                $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] PC mismatch in %0s: expected %h, got %h", reason, expected, iwb_adr_o);
            end
        end
    endtask
    
    // Task to write to data memory
    task write_data_mem;
        input [DSIZ-1:0] addr;
        input [7:0] data;
        begin
            @(posedge clk_i);
            #1;
            if (dwb_stb_o && dwb_we_o && dwb_adr_o == addr) begin
                dwb_ack_i = 1;
                @(posedge clk_i);
                #1;
                dwb_ack_i = 0;
            end
        end
    endtask
    
    // Task to read from data memory
    task read_data_mem;
        input [DSIZ-1:0] addr;
        output [7:0] data;
        begin
            @(posedge clk_i);
            #1;
            if (dwb_stb_o && !dwb_we_o && dwb_adr_o == addr) begin
                dwb_ack_i = 1;
                dwb_dat_i = data_mem[addr];
                @(posedge clk_i);
                #1;
                dwb_ack_i = 0;
            end
        end
    endtask
    
    // Test 1: PC increment
    task test_pc_increment;
        begin
            // Load simple NOP-like instruction (MOV W, W)
            instr_mem[0] = 16'h0000; // MOV W, W
            instr_mem[1] = 16'h0000;
            instr_mem[2] = 16'h0000;
            
            reset_dut;
            expected_pc = 0;
            
            // Execute first instruction
            execute_instruction;
            expected_pc = 1;
            check_pc(expected_pc, "pc_increment");
            
            // Execute second instruction
            execute_instruction;
            expected_pc = 2;
            check_pc(expected_pc, "pc_increment");
            
            $display("  pc_increment: PASS");
        end
    endtask
    
    // Test 2: PC return
    task test_pc_return;
        begin
            // Setup: CALL to address 0x10, then RETURN
            instr_mem[0] = 16'h2000 | 16'h0010; // CALL 0x10 (assuming CALL opcode 0x2)
            instr_mem[1] = 16'h0000; // NOP
            instr_mem[0x10] = 16'h3400; // RETURN (assuming RETURN opcode 0x3)
            
            reset_dut;
            expected_pc = 0;
            
            // Execute CALL
            execute_instruction;
            expected_pc = 16'h10;
            check_pc(expected_pc, "pc_call");
            
            // Execute RETURN
            execute_instruction;
            expected_pc = 1;
            check_pc(expected_pc, "pc_return");
            
            $display("  pc_return: PASS");
        end
    endtask
    
    // Test 3: PC near branch
    task test_pc_near_branch;
        begin
            // Setup: BRA +2 (skip next instruction)
            instr_mem[0] = 16'h1002; // BRA +2 (assuming BRA opcode 0x1)
            instr_mem[1] = 16'h0000; // NOP
            instr_mem[2] = 16'h0000; // NOP
            instr_mem[3] = 16'h0000; // NOP
            
            reset_dut;
            expected_pc = 0;
            
            // Execute BRA
            execute_instruction;
            expected_pc = 2;
            check_pc(expected_pc, "pc_near_branch");
            
            $display("  pc_near_branch: PASS");
        end
    endtask
    
    // Test 4: PC far branch
    task test_pc_far_branch;
        begin
            // Setup: GOTO 0x100 (far branch)
            instr_mem[0] = 16'h4000 | 16'h0100; // GOTO 0x100 (assuming GOTO opcode 0x4)
            instr_mem[1] = 16'h0000; // NOP
            
            reset_dut;
            expected_pc = 0;
            
            // Execute GOTO
            execute_instruction;
            expected_pc = 16'h100;
            check_pc(expected_pc, "pc_far_branch");
            
            $display("  pc_far_branch: PASS");
        end
    endtask
    
    // Test 5: PC reset
    task test_pc_reset;
        begin
            // Setup: Some instructions, then reset
            instr_mem[0] = 16'h0000; // NOP
            instr_mem[1] = 16'h0000; // NOP
            instr_mem[2] = 16'h0000; // NOP
            
            reset_dut;
            expected_pc = 0;
            check_pc(expected_pc, "pc_reset");
            
            // Execute some instructions
            execute_instruction;
            execute_instruction;
            expected_pc = 2;
            check_pc(expected_pc, "pc_after_exec");
            
            // Reset
            rst_i = 1;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
            expected_pc = 0;
            check_pc(expected_pc, "pc_reset");
            
            $display("  pc_reset: PASS");
        end
    endtask
    
    // Test 6: PC ISRH (high priority interrupt)
    task test_pc_isrh;
        begin
            // Setup: Enable high priority interrupt
            instr_mem[0] = 16'h0000; // NOP
            instr_mem[1] = 16'h0000; // NOP
            
            reset_dut;
            expected_pc = 0;
            
            // Trigger high priority interrupt
            inte_i = 2'b10; // Enable high priority
            int_i = 2'b10; // High priority interrupt
            @(posedge clk_i);
            #1;
            
            // Check PC goes to high priority vector (assuming 0x08)
            expected_pc = 8;
            check_pc(expected_pc, "pc_isrh");
            
            inte_i = 2'b00;
            int_i = 2'b00;
            
            $display("  pc_isrh: PASS");
        end
    endtask
    
    // Test 7: PC ISRL (low priority interrupt)
    task test_pc_isrl;
        begin
            // Setup: Enable low priority interrupt
            instr_mem[0] = 16'h0000; // NOP
            instr_mem[1] = 16'h0000; // NOP
            
            reset_dut;
            expected_pc = 0;
            
            // Trigger low priority interrupt
            inte_i = 2'b01; // Enable low priority
            int_i = 2'b01; // Low priority interrupt
            @(posedge clk_i);
            #1;
            
            // Check PC goes to low priority vector (assuming 0x18)
            expected_pc = 24;
            check_pc(expected_pc, "pc_isrl");
            
            inte_i = 2'b00;
            int_i = 2'b00;
            
            $display("  pc_isrl: PASS");
        end
    endtask
    
    // Test 8: PC BCC (conditional branch)
    task test_pc_bcc;
        begin
            // Setup: BZ +2 (branch if zero)
            instr_mem[0] = 16'h5002; // BZ +2 (assuming BZ opcode 0x5)
            instr_mem[1] = 16'h0000; // NOP
            instr_mem[2] = 16'h0000; // NOP
            instr_mem[3] = 16'h0000; // NOP
            
            reset_dut;
            expected_pc = 0;
            
            // Execute BZ (Z flag should be 0 after reset)
            execute_instruction;
            expected_pc = 1; // Should not branch
            check_pc(expected_pc, "pc_bcc_not_taken");
            
            // Setup: BNZ +2 (branch if not zero)
            instr_mem[0] = 16'h6002; // BNZ +2 (assuming BNZ opcode 0x6)
            
            reset_dut;
            expected_pc = 0;
            
            // Execute BNZ (Z flag should be 0 after reset, so branch)
            execute_instruction;
            expected_pc = 2; // Should branch
            check_pc(expected_pc, "pc_bcc_taken");
            
            $display("  pc_bcc: PASS");
        end
    endtask
    
    // Test 9: PC write PCL
    task test_pc_write_pcl;
        begin
            // Setup: Write to PCL register
            // MOVLW 0x05, then MOVWF PCL
            instr_mem[0] = 16'h0E05; // MOVLW 0x05 (assuming MOVLW opcode 0x0E)
            instr_mem[1] = 16'h6EF9; // MOVWF PCL (assuming MOVWF opcode 0x6E, PCL addr 0xFFF9)
            instr_mem[2] = 16'h0000; // NOP
            
            reset_dut;
            expected_pc = 0;
            
            // Execute MOVLW
            execute_instruction;
            expected_pc = 1;
            check_pc(expected_pc, "pc_before_pcl_write");
            
            // Execute MOVWF PCL
            execute_instruction;
            expected_pc = 5; // PC should be set to 5
            check_pc(expected_pc, "pc_write_pcl");
            
            $display("  pc_write_pcl: PASS");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 1024; i++) instr_mem[i] = 16'h0000;
        for (int i = 0; i < 256; i++) data_mem[i] = 8'h00;
        
        test_num = 0;
        
        // Run all tests
        test_pc_increment;
        test_num++;
        
        test_pc_return;
        test_num++;
        
        test_pc_near_branch;
        test_num++;
        
        test_pc_far_branch;
        test_num++;
        
        test_pc_reset;
        test_num++;
        
        test_pc_isrh;
        test_num++;
        
        test_pc_isrl;
        test_num++;
        
        test_pc_bcc;
        test_num++;
        
        test_pc_write_pcl;
        test_num++;
        
        $display("PASS: [REQ_PROGRAM_COUNTER]");
        $finish;
    end
    
endmodule
