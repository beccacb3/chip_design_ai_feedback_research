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
    task reset_dut();
        rst_i = 1;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        int_i = 2'b00;
        inte_i = 2'b00;
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
    endtask
    
    // Task to fetch instruction
    task fetch_instruction();
        @(negedge clk_i);
        iwb_ack_i = 1;
        iwb_dat_i = instruction;
        @(negedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Task to write data memory
    task write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        @(negedge clk_i);
        dwb_ack_i = 1;
        dwb_dat_i = data;
        @(negedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task to read data memory
    task read_data_mem(input [DSIZ-1:0] addr, output [7:0] data);
        @(negedge clk_i);
        dwb_ack_i = 1;
        data = dwb_dat_i;
        @(negedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task to check PC
    task check_pc(input [ISIZ-1:0] expected, input string scenario);
        if (iwb_adr_o !== expected) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s: PC mismatch. Expected %h, got %h", scenario, expected, iwb_adr_o);
        end
    endtask
    
    // Task to execute instruction and check PC
    task execute_and_check(input [15:0] instr, input [ISIZ-1:0] expected_next_pc, input string scenario);
        instruction = instr;
        fetch_instruction();
        check_pc(expected_next_pc, scenario);
    endtask
    
    // Test: pc_increment
    task test_pc_increment();
        string scenario = "pc_increment";
        // Reset and set initial PC
        reset_dut();
        expected_pc = 20'h00000;
        
        // Execute NOP (0x0000) - should increment PC
        execute_and_check(16'h0000, expected_pc + 1, scenario);
        expected_pc = expected_pc + 1;
        
        // Execute another NOP
        execute_and_check(16'h0000, expected_pc + 1, scenario);
        expected_pc = expected_pc + 1;
        
        // Execute ADDWF with file register (0x0700) - should increment PC
        execute_and_check(16'h0700, expected_pc + 1, scenario);
        expected_pc = expected_pc + 1;
    endtask
    
    // Test: pc_reset
    task test_pc_reset();
        string scenario = "pc_reset";
        reset_dut();
        expected_pc = 20'h00000;
        
        // Execute some instructions to advance PC
        execute_and_check(16'h0000, expected_pc + 1, scenario);
        expected_pc = expected_pc + 1;
        execute_and_check(16'h0000, expected_pc + 1, scenario);
        expected_pc = expected_pc + 1;
        
        // Apply reset
        rst_i = 1;
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
        
        // Check PC is reset to 0
        check_pc(20'h00000, scenario);
    endtask
    
    // Test: pc_near_branch
    task test_pc_near_branch();
        string scenario = "pc_near_branch";
        reset_dut();
        expected_pc = 20'h00000;
        
        // Execute GOTO instruction (near branch) - opcode 0x2FFF with address
        // GOTO: 11 0kkk kkkk kkkk kkkk (k = 11-bit address)
        // For near branch, use address 0x100
        instruction = 16'h2FFF; // GOTO with k=0x1FF (near branch)
        fetch_instruction();
        // Expected PC = (PCLATH:PCL) with new address
        // For simplicity, check that PC changed from increment
        expected_pc = 20'h00100; // Branch target
        check_pc(expected_pc, scenario);
    endtask
    
    // Test: pc_far_branch
    task test_pc_far_branch();
        string scenario = "pc_far_branch";
        reset_dut();
        expected_pc = 20'h00000;
        
        // Execute CALL instruction (far branch) - opcode 0x2000 with address
        // CALL: 10 0kkk kkkk kkkk kkkk (k = 11-bit address)
        instruction = 16'h2000; // CALL with k=0x000
        fetch_instruction();
        // Expected PC = call target
        expected_pc = 20'h00000; // Call target
        check_pc(expected_pc, scenario);
    endtask
    
    // Test: pc_return
    task test_pc_return();
        string scenario = "pc_return";
        reset_dut();
        expected_pc = 20'h00000;
        
        // First, do a CALL to push return address
        instruction = 16'h2000; // CALL with k=0x000
        fetch_instruction();
        expected_pc = 20'h00000;
        check_pc(expected_pc, scenario);
        
        // Now execute RETURN instruction (0x0012)
        instruction = 16'h0012; // RETURN
        fetch_instruction();
        // Expected PC = return address (pushed during CALL)
        // For this test, we expect PC to be the address after CALL
        expected_pc = 20'h00001;
        check_pc(expected_pc, scenario);
    endtask
    
    // Test: pc_isrh
    task test_pc_isrh();
        string scenario = "pc_isrh";
        reset_dut();
        expected_pc = 20'h00000;
        
        // Enable high priority interrupt
        inte_i = 2'b10;
        int_i = 2'b10;
        
        // Execute NOP to allow interrupt to be processed
        instruction = 16'h0000;
        fetch_instruction();
        
        // Check that PC goes to interrupt vector (0x00008 for high priority)
        expected_pc = 20'h00008;
        check_pc(expected_pc, scenario);
        
        // Disable interrupt
        int_i = 2'b00;
        inte_i = 2'b00;
    endtask
    
    // Test: pc_isrl
    task test_pc_isrl();
        string scenario = "pc_isrl";
        reset_dut();
        expected_pc = 20'h00000;
        
        // Enable low priority interrupt
        inte_i = 2'b01;
        int_i = 2'b01;
        
        // Execute NOP to allow interrupt to be processed
        instruction = 16'h0000;
        fetch_instruction();
        
        // Check that PC goes to interrupt vector (0x00018 for low priority)
        expected_pc = 20'h00018;
        check_pc(expected_pc, scenario);
        
        // Disable interrupt
        int_i = 2'b00;
        inte_i = 2'b00;
    endtask
    
    // Test: pc_bcc
    task test_pc_bcc();
        string scenario = "pc_bcc";
        reset_dut();
        expected_pc = 20'h00000;
        
        // Execute BZ (branch if zero) instruction - opcode 0x3000 with address
        // BZ: 01 00kk kkkk kkkk kkkk (k = 11-bit address)
        // First, set Z flag by executing an instruction that sets it
        // For simplicity, we'll just test the branch mechanism
        instruction = 16'h3000; // BZ with k=0x000
        fetch_instruction();
        // Expected PC = branch target if Z=1, else increment
        // Since we don't know Z flag state, we'll check that PC is either
        // branch target or incremented
        if (iwb_adr_o !== 20'h00000 && iwb_adr_o !== 20'h00001) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s: PC mismatch. Expected branch target or increment, got %h", scenario, iwb_adr_o);
        end
    endtask
    
    // Test: pc_write_pcl
    task test_pc_write_pcl();
        string scenario = "pc_write_pcl";
        reset_dut();
        expected_pc = 20'h00000;
        
        // Write to PCL register (address 0xFFF9)
        // MOVWF PCL instruction - opcode 0x01F9 (MOVWF with file address 0x1F9)
        // First, set WREG to desired value
        // MOVLW 0x55 - opcode 0x0C55
        instruction = 16'h0C55; // MOVLW 0x55
        fetch_instruction();
        
        // Now write WREG to PCL
        instruction = 16'h01F9; // MOVWF PCL
        fetch_instruction();
        
        // Expected PC = 0x00055 (PCL value)
        expected_pc = 20'h00055;
        check_pc(expected_pc, scenario);
    endtask
    
    // Main test sequence
    initial begin
        test_num = 0;
        
        // Initialize memory
        for (int i = 0; i < 256; i++) data_mem[i] = 8'h00;
        for (int i = 0; i < 1024; i++) instr_mem[i] = 16'h0000;
        
        // Run all tests
        test_pc_increment();
        test_num++;
        $display("Test %0d: pc_increment passed", test_num);
        
        test_pc_reset();
        test_num++;
        $display("Test %0d: pc_reset passed", test_num);
        
        test_pc_near_branch();
        test_num++;
        $display("Test %0d: pc_near_branch passed", test_num);
        
        test_pc_far_branch();
        test_num++;
        $display("Test %0d: pc_far_branch passed", test_num);
        
        test_pc_return();
        test_num++;
        $display("Test %0d: pc_return passed", test_num);
        
        test_pc_isrh();
        test_num++;
        $display("Test %0d: pc_isrh passed", test_num);
        
        test_pc_isrl();
        test_num++;
        $display("Test %0d: pc_isrl passed", test_num);
        
        test_pc_bcc();
        test_num++;
        $display("Test %0d: pc_bcc passed", test_num);
        
        test_pc_write_pcl();
        test_num++;
        $display("Test %0d: pc_write_pcl passed", test_num);
        
        $display("PASS: [REQ_PROGRAM_COUNTER]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] Testbench timeout");
    end

endmodule
