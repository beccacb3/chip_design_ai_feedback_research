`timescale 1ns/1ps

module tb_REQ_DATA_MEMORY_WRITE;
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
    logic [7:0] expected_data_mem [0:4095];
    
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
    
    // Instruction memory model
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= instruction_mem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory model
    always @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o) begin
            data_mem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1;
        end else if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i <= data_mem[dwb_adr_o];
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Helper task to load instruction
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        instruction_mem[addr] = instr;
    endtask
    
    // Helper task to reset DUT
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
        @(posedge clk_i);
    endtask
    
    // Helper task to wait for data write
    task wait_for_data_write(output [DSIZ-1:0] addr, output [7:0] data);
        // Wait for strobe and write enable
        wait (dwb_stb_o && dwb_we_o);
        addr = dwb_adr_o;
        data = dwb_dat_o;
        // Wait for ack
        wait (dwb_ack_i);
        @(posedge clk_i);
    endtask
    
    // Helper task to execute N instructions
    task execute_instructions(input int count);
        repeat (count) @(posedge clk_i);
    endtask
    
    // Test 1: write_to_file - Write result to data memory file
    task test_write_to_file();
        logic [DSIZ-1:0] addr;
        logic [7:0] data;
        
        $display("  Testing write_to_file...");
        reset_dut();
        
        // Load MOVWF instruction (write WREG to file register)
        // MOVWF 0x100 - opcode: 00 0001 0000 0000 0000 (simplified)
        // Using actual instruction encoding: MOVWF f = 00 0001 ffff ffff
        load_instruction(0, 16'b00_0001_0001_0000_0000); // MOVWF 0x100
        
        // Execute
        execute_instructions(10);
        
        // Check data write occurred
        wait_for_data_write(addr, data);
        if (addr !== 12'h100) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_file: incorrect address %h, expected 100", addr);
        end
        if (data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_file: incorrect data %h, expected 00", data);
        end
        $display("  write_to_file: PASS");
    endtask
    
    // Test 2: write_to_wreg - Write result to WREG (special function register)
    task test_write_to_wreg();
        logic [DSIZ-1:0] addr;
        logic [7:0] data;
        
        $display("  Testing write_to_wreg...");
        reset_dut();
        
        // Load MOVLW 0x42 (move literal to WREG)
        // MOVLW k = 11 00xx kkkk kkkk
        load_instruction(0, 16'b11_00_00_0100_0010); // MOVLW 0x42
        
        // Execute
        execute_instructions(10);
        
        // Check WREG write (address 0xFFE8)
        wait_for_data_write(addr, data);
        if (addr !== 12'hFE8) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_wreg: incorrect address %h, expected FE8", addr);
        end
        if (data !== 8'h42) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_wreg: incorrect data %h, expected 42", data);
        end
        $display("  write_to_wreg: PASS");
    endtask
    
    // Test 3: write_to_ext - Write to external data memory
    task test_write_to_ext();
        logic [DSIZ-1:0] addr;
        logic [7:0] data;
        
        $display("  Testing write_to_ext...");
        reset_dut();
        
        // Load MOVWF 0x200 (write to external memory)
        load_instruction(0, 16'b00_0001_0010_0000_0000); // MOVWF 0x200
        
        // Execute
        execute_instructions(10);
        
        // Check data write occurred
        wait_for_data_write(addr, data);
        if (addr !== 12'h200) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_ext: incorrect address %h, expected 200", addr);
        end
        if (data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_ext: incorrect data %h, expected 00", data);
        end
        $display("  write_to_ext: PASS");
    endtask
    
    // Test 4: data_bus_active - Verify data bus signals are active during write
    task test_data_bus_active();
        logic [DSIZ-1:0] addr;
        logic [7:0] data;
        logic saw_stb, saw_we;
        
        $display("  Testing data_bus_active...");
        reset_dut();
        
        // Load MOVWF 0x300
        load_instruction(0, 16'b00_0001_0011_0000_0000); // MOVWF 0x300
        
        // Execute
        execute_instructions(10);
        
        // Check data bus activity
        saw_stb = 0;
        saw_we = 0;
        wait (dwb_stb_o && dwb_we_o);
        saw_stb = dwb_stb_o;
        saw_we = dwb_we_o;
        
        if (!saw_stb) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: strobe not active during write");
        end
        if (!saw_we) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: write enable not active during write");
        end
        
        // Verify address and data are driven
        wait_for_data_write(addr, data);
        if (addr !== 12'h300) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: incorrect address %h, expected 300", addr);
        end
        if (data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: incorrect data %h, expected 00", data);
        end
        $display("  data_bus_active: PASS");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
        end
        for (int i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
            expected_data_mem[i] = 8'h00;
        end
        
        $display("Starting REQ_DATA_MEMORY_WRITE tests...");
        
        test_write_to_file();
        test_write_to_wreg();
        test_write_to_ext();
        test_data_bus_active();
        
        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Test timeout");
    end
    
endmodule
