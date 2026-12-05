`timescale 1ns/1ps

module tb_REQ_MULTIPLY;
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
    wire [7:0] dwb_dat_o;  // Changed to wire for continuous assignment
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
    localparam [15:0] aPRODL = 16'hFFF3;
    localparam [15:0] aPRODH = 16'hFFF4;
    localparam [15:0] aWREG = 16'hFFE8;
    
    // Instruction opcodes (based on ae18 core instruction set)
    // MULWF: Multiply WREG with file register, result in PRODH:PRODL
    localparam [15:0] OP_MULWF = 16'h0000; // Placeholder - actual opcode depends on DUT encoding
    // MOVWF: Move WREG to file register
    localparam [15:0] OP_MOVWF = 16'h0001; // Placeholder - actual opcode depends on DUT encoding
    
    // Test state
    logic [7:0] expected_prodl, expected_prodh;
    logic [7:0] wreg_val;
    logic [7:0] file_val;
    logic [15:0] expected_product;
    logic [15:0] instruction_mem [0:255]; // Simple instruction memory
    logic [7:0] data_mem [0:255]; // Simple data memory
    int pc;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_MULTIPLY] Simulation timeout");
    end
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst_i = 1;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            int_i = 2'b00;
            inte_i = 2'b00;
            pc = 0;
            // Initialize memory
            for (int i = 0; i < 256; i++) begin
                instruction_mem[i] = 16'h0000;
                data_mem[i] = 8'h00;
            end
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to handle instruction fetch
    task handle_instruction_fetch();
        begin
            // Wait for instruction request
            wait(iwb_stb_o && !iwb_we_o);
            // Provide instruction from memory
            iwb_dat_i = instruction_mem[iwb_adr_o[7:0]];
            iwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            iwb_ack_i = 0;
        end
    endtask
    
    // Task to handle data memory access
    task handle_data_access();
        begin
            // Wait for data request
            wait(dwb_stb_o);
            if (dwb_we_o) begin
                // Write operation
                data_mem[dwb_adr_o[7:0]] = dwb_dat_o;
                dwb_ack_i = 1;
                @(posedge clk_i);
                #1;
                dwb_ack_i = 0;
            end else begin
                // Read operation
                dwb_dat_i = data_mem[dwb_adr_o[7:0]];
                dwb_ack_i = 1;
                @(posedge clk_i);
                #1;
                dwb_ack_i = 0;
            end
        end
    endtask
    
    // Task to execute a single instruction
    task execute_instruction(input [15:0] instr);
        begin
            // Store instruction in memory
            instruction_mem[pc] = instr;
            pc++;
            // Handle instruction fetch
            handle_instruction_fetch();
            // Handle any data accesses that follow
            fork
                begin
                    // Monitor for data accesses
                    while (dwb_stb_o) begin
                        handle_data_access();
                    end
                end
            join_none
            // Wait for instruction execution to complete
            #20;
        end
    endtask
    
    // Task to load WREG with a value
    task load_wreg(input [7:0] value);
        begin
            // Use MOVLW instruction (move literal to WREG)
            // This is a placeholder - actual opcode depends on DUT
            // For testing, we'll directly write to WREG SFR
            // First, set up a MOVWF instruction to write to WREG
            instruction_mem[pc] = OP_MOVWF;
            pc++;
            handle_instruction_fetch();
            // Then write the value to WREG through data bus
            wait(dwb_stb_o && dwb_we_o);
            if (dwb_adr_o !== aWREG[11:0]) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] Unexpected address for WREG write");
            end
            dwb_dat_o = value;
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
        end
    endtask
    
    // Task to execute multiply operation
    task execute_multiply(input [7:0] operand1, input [7:0] operand2);
        begin
            // Load WREG with first operand
            load_wreg(operand1);
            // Store second operand in a file register (use address 0x20)
            data_mem[8'h20] = operand2;
            // Execute MULWF instruction
            instruction_mem[pc] = OP_MULWF;
            pc++;
            handle_instruction_fetch();
            // Handle data access for reading file register
            handle_data_access();
            // Wait for multiply to complete
            #20;
            // Read results
            expected_product = operand1 * operand2;
            expected_prodl = expected_product[7:0];
            expected_prodh = expected_product[15:8];
        end
    endtask
    
    // Task to write directly to PRODH
    task write_prodh(input [7:0] value);
        begin
            // Use MOVWF instruction to write to PRODH
            instruction_mem[pc] = OP_MOVWF;
            pc++;
            handle_instruction_fetch();
            // Handle data write to PRODH
            wait(dwb_stb_o && dwb_we_o);
            if (dwb_adr_o !== aPRODH[11:0]) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] Unexpected address for PRODH write");
            end
            dwb_dat_o = value;
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
            expected_prodh = value;
        end
    endtask
    
    // Task to write directly to PRODL
    task write_prodl(input [7:0] value);
        begin
            // Use MOVWF instruction to write to PRODL
            instruction_mem[pc] = OP_MOVWF;
            pc++;
            handle_instruction_fetch();
            // Handle data write to PRODL
            wait(dwb_stb_o && dwb_we_o);
            if (dwb_adr_o !== aPRODL[11:0]) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] Unexpected address for PRODL write");
            end
            dwb_dat_o = value;
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
            expected_prodl = value;
        end
    endtask
    
    // Task to read PRODH
    task read_prodh(output [7:0] value);
        begin
            // Use MOVF instruction to read PRODH (placeholder)
            instruction_mem[pc] = 16'h0002; // MOVF placeholder
            pc++;
            handle_instruction_fetch();
            // Handle data read from PRODH
            wait(dwb_stb_o && !dwb_we_o);
            if (dwb_adr_o !== aPRODH[11:0]) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] Unexpected address for PRODH read");
            end
            value = data_mem[aPRODH[7:0]];
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
        end
    endtask
    
    // Task to read PRODL
    task read_prodl(output [7:0] value);
        begin
            // Use MOVF instruction to read PRODL (placeholder)
            instruction_mem[pc] = 16'h0002; // MOVF placeholder
            pc++;
            handle_instruction_fetch();
            // Handle data read from PRODL
            wait(dwb_stb_o && !dwb_we_o);
            if (dwb_adr_o !== aPRODL[11:0]) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] Unexpected address for PRODL read");
            end
            value = data_mem[aPRODL[7:0]];
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
        end
    endtask
    
    // Task to verify product registers
    task verify_product();
        begin
            logic [7:0] read_prodl_val, read_prodh_val;
            read_prodl(read_prodl_val);
            read_prodh(read_prodh_val);
            if (read_prodl_val !== expected_prodl) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] PRODL mismatch: expected %02h, got %02h", expected_prodl, read_prodl_val);
            end
            if (read_prodh_val !== expected_prodh) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] PRODH mismatch: expected %02h, got %02h", expected_prodh, read_prodh_val);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst_i = 0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: multiply_zero_operand
        $display("Testing multiply_zero_operand");
        execute_multiply(8'h00, 8'h00);
        verify_product();
        
        // Test 2: multiply_nonzero_operands
        $display("Testing multiply_nonzero_operands");
        execute_multiply(8'h05, 8'h03);
        verify_product();
        
        // Test 3: multiply_maximum_operands
        $display("Testing multiply_maximum_operands");
        execute_multiply(8'hFF, 8'hFF);
        verify_product();
        
        // Test 4: write_prodh (direct write to PRODH)
        $display("Testing write_prodh");
        write_prodh(8'hAB);
        // Verify PRODH was written
        begin
            logic [7:0] read_val;
            read_prodh(read_val);
            if (read_val !== expected_prodh) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] Direct PRODH write failed: expected %02h, got %02h", expected_prodh, read_val);
            end
        end
        
        // Test 5: write_prodl (direct write to PRODL)
        $display("Testing write_prodl");
        write_prodl(8'hCD);
        // Verify PRODL was written
        begin
            logic [7:0] read_val;
            read_prodl(read_val);
            if (read_val !== expected_prodl) begin
                $fatal(1, "FAIL: [REQ_MULTIPLY] Direct PRODL write failed: expected %02h, got %02h", expected_prodl, read_val);
            end
        end
        
        // Test 6: multiply_operation (full multiply with both operands)
        $display("Testing multiply_operation");
        execute_multiply(8'h12, 8'h34);
        verify_product();
        
        // All tests passed
        $display("PASS: [REQ_MULTIPLY]");
        $finish;
    end
    
endmodule
