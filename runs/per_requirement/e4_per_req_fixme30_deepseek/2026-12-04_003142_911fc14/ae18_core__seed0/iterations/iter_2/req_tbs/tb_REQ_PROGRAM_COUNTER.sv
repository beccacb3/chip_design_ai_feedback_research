`timescale 1ns/1ps

module tb_REQ_PROGRAM_COUNTER;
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
    
    // Testbench control
    integer test_count = 0;
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:255];
    
    // Wishbone response state
    logic iwb_ack_pending, dwb_ack_pending;
    logic [15:0] iwb_dat_reg;
    logic [7:0] dwb_dat_reg;
    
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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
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
    
    // Synchronous Wishbone response
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_pending <= 0;
            dwb_ack_pending <= 0;
            iwb_dat_reg <= 16'h0000;
            dwb_dat_reg <= 8'h00;
        end else begin
            // Instruction bus response
            if (iwb_stb_o && !iwb_we_o && !iwb_ack_pending) begin
                iwb_dat_reg <= instruction_mem[iwb_adr_o[7:0]];
                iwb_ack_pending <= 1;
            end else if (iwb_ack_pending) begin
                iwb_ack_pending <= 0;
            end
            
            // Data bus response
            if (dwb_stb_o && !dwb_ack_pending) begin
                if (dwb_we_o) begin
                    data_mem[dwb_adr_o[7:0]] <= dwb_dat_o;
                    dwb_dat_reg <= 8'h00;
                end else begin
                    dwb_dat_reg <= data_mem[dwb_adr_o[7:0]];
                end
                dwb_ack_pending <= 1;
            end else if (dwb_ack_pending) begin
                dwb_ack_pending <= 0;
            end
        end
    end
    
    // Assign acknowledge and data outputs
    assign iwb_ack_i = iwb_ack_pending;
    assign iwb_dat_i = iwb_dat_reg;
    assign dwb_ack_i = dwb_ack_pending;
    assign dwb_dat_i = dwb_dat_reg;
    
    // Reset task
    task automatic do_reset();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask
    
    // Wait for instruction fetch with timeout
    task automatic wait_fetch();
        integer timeout_count;
        timeout_count = 0;
        @(posedge clk_i);
        while (!iwb_stb_o) begin
            @(posedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] Timeout waiting for instruction fetch");
            end
        end
        // Wait for acknowledge to complete
        while (iwb_ack_pending) begin
            @(posedge clk_i);
        end
        @(posedge clk_i);
    endtask
    
    // Check PC value
    task automatic check_pc(input [ISIZ-1:0] expected, input string test_name);
        @(posedge clk_i);
        if (iwb_adr_o !== expected) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s: Expected PC=0x%0h, got 0x%0h", 
                   test_name, expected, iwb_adr_o);
        end
        test_count++;
    endtask
    
    // Test: PC increment
    task automatic test_pc_increment();
        string test_name = "pc_increment";
        // Load NOP instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        
        do_reset();
        // After reset, PC should be 0
        check_pc(20'h00000, test_name);
        
        // Execute first instruction, PC should increment to 1
        wait_fetch();
        check_pc(20'h00001, test_name);
        
        // Execute second instruction, PC should increment to 2
        wait_fetch();
        check_pc(20'h00002, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC return
    task automatic test_pc_return();
        string test_name = "pc_return";
        // Load CALL to address 0x10, then RETURN
        write_instruction(8'h00, 16'h2000 | 16'h0010); // CALL 0x10
        write_instruction(8'h01, 16'h0000); // NOP (return address)
        write_instruction(8'h10, 16'h3400); // RETURN
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute CALL
        wait_fetch();
        // PC should be at call target
        check_pc(20'h00010, test_name);
        
        // Execute RETURN
        wait_fetch();
        // PC should return to address after CALL
        check_pc(20'h00001, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC near branch
    task automatic test_pc_near_branch();
        string test_name = "pc_near_branch";
        // Load BRA (near branch) to address 0x05
        write_instruction(8'h00, 16'h1000 | 16'h0005); // BRA 0x05
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        write_instruction(8'h03, 16'h0000); // NOP
        write_instruction(8'h04, 16'h0000); // NOP
        write_instruction(8'h05, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute BRA
        wait_fetch();
        // PC should be at branch target
        check_pc(20'h00005, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC far branch
    task automatic test_pc_far_branch();
        string test_name = "pc_far_branch";
        // Load GOTO (far branch) to address 0x100
        write_instruction(8'h00, 16'h1800 | 16'h0100); // GOTO 0x100
        write_instruction(8'h01, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute GOTO
        wait_fetch();
        // PC should be at far branch target
        check_pc(20'h00100, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC reset
    task automatic test_pc_reset();
        string test_name = "pc_reset";
        // Load some instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute a few instructions
        wait_fetch();
        wait_fetch();
        check_pc(20'h00002, test_name);
        
        // Apply reset
        do_reset();
        check_pc(20'h00000, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC interrupt high priority
    task automatic test_pc_isrh();
        string test_name = "pc_isrh";
        // Load NOP instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Trigger high priority interrupt
        int_i = 2'b10;
        inte_i = 2'b10;
        @(posedge clk_i);
        @(posedge clk_i);
        
        // PC should jump to high interrupt vector (0x08)
        check_pc(20'h00008, test_name);
        
        int_i = 2'b00;
        inte_i = 2'b00;
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC interrupt low priority
    task automatic test_pc_isrl();
        string test_name = "pc_isrl";
        // Load NOP instructions
        write_instruction(8'h00, 16'h0000); // NOP
        write_instruction(8'h01, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Trigger low priority interrupt
        int_i = 2'b01;
        inte_i = 2'b01;
        @(posedge clk_i);
        @(posedge clk_i);
        
        // PC should jump to low interrupt vector (0x18)
        check_pc(20'h00018, test_name);
        
        int_i = 2'b00;
        inte_i = 2'b00;
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC conditional branch
    task automatic test_pc_bcc();
        string test_name = "pc_bcc";
        // Load BZ (branch if zero) to address 0x03
        write_instruction(8'h00, 16'h0E00 | 16'h0003); // BZ 0x03
        write_instruction(8'h01, 16'h0000); // NOP
        write_instruction(8'h02, 16'h0000); // NOP
        write_instruction(8'h03, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute BZ (Z flag should be 0 after reset)
        wait_fetch();
        // Since Z=0, branch should not be taken
        check_pc(20'h00001, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Test: PC write via PCL
    task automatic test_pc_write_pcl();
        string test_name = "pc_write_pcl";
        // Load MOVLW 0x05, then MOVWF PCL
        write_instruction(8'h00, 16'h3005); // MOVLW 0x05
        write_instruction(8'h01, 16'h00F9); // MOVWF PCL (0xFFF9)
        write_instruction(8'h02, 16'h0000); // NOP
        
        do_reset();
        check_pc(20'h00000, test_name);
        
        // Execute MOVLW
        wait_fetch();
        check_pc(20'h00001, test_name);
        
        // Execute MOVWF PCL
        wait_fetch();
        // PC should be written with 0x05
        check_pc(20'h00005, test_name);
        
        $display("  [%s] PASSED", test_name);
    endtask
    
    // Helper task to write instruction
    task automatic write_instruction(input [15:0] addr, input [15:0] data);
        instruction_mem[addr] = data;
    endtask
    
    // Main test sequence
    initial begin
        integer i;
        for (i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
            data_mem[i] = 8'h00;
        end
        
        $display("Starting REQ_PROGRAM_COUNTER tests...");
        
        test_pc_increment();
        test_pc_return();
        test_pc_near_branch();
        test_pc_far_branch();
        test_pc_reset();
        test_pc_isrh();
        test_pc_isrl();
        test_pc_bcc();
        test_pc_write_pcl();
        
        $display("PASS: [REQ_PROGRAM_COUNTER]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] Testbench timeout");
    end
    
endmodule
