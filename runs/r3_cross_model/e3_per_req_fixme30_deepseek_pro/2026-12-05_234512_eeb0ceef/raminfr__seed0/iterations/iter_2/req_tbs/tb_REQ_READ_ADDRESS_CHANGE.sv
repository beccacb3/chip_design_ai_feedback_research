module tb_REQ_READ_ADDRESS_CHANGE;

    // DUT parameters
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;

    // Testbench signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    wire  [DATA_WIDTH-1:0] dpo;

    // Expected memory model
    logic [DATA_WIDTH-1:0] mem_model [0:DEPTH-1];

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Task to initialize memory model and DUT memory
    task automatic init_memory;
        integer i;
        logic [ADDR_WIDTH-1:0] addr_val;
        logic [DATA_WIDTH-1:0] data_val;
        // Initialize memory model with known pattern
        for (i = 0; i < DEPTH; i++) begin
            mem_model[i] = 8'h00;
        end
        // Write initial values to DUT memory through normal write operations
        we = 1'b0;
        a = '0;
        di = '0;
        dpra = '0;
        @(negedge clk);
        for (i = 0; i < DEPTH; i++) begin
            we = 1'b1;
            addr_val = i;
            a = addr_val;
            data_val = i[7:0] + 8'h10;
            di = data_val;
            mem_model[i] = data_val;
            @(negedge clk);
        end
        we = 1'b0;
        @(negedge clk);
    endtask

    // Task to check dpo output against expected value
    task automatic check_dpo;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] expected;
        input string context;
        if (dpo !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpra=%0d, expected dpo=0x%0h, got dpo=0x%0h",
                   context, addr, expected, dpo);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        we = 1'b0;
        a = '0;
        di = '0;
        dpra = '0;

        // Initialize memory
        init_memory();

        // Test scenario: read_first_clock_low
        // Change dpra while clock is low, verify immediate output change
        begin
            @(negedge clk); // Ensure clock is low
            #2; // Allow settling after edge
            dpra = 4'd0;
            #2; // Allow combinational propagation
            check_dpo(4'd0, mem_model[0], "read_first_clock_low addr=0");
            
            dpra = 4'd5;
            #2;
            check_dpo(4'd5, mem_model[5], "read_first_clock_low addr=5");
            
            dpra = 4'd10;
            #2;
            check_dpo(4'd10, mem_model[10], "read_first_clock_low addr=10");
            
            dpra = 4'd15;
            #2;
            check_dpo(4'd15, mem_model[15], "read_first_clock_low addr=15");
        end

        // Test scenario: read_last_clock_low
        // Change dpra to last address while clock is low
        begin
            @(negedge clk); // Ensure clock is low
            #2;
            dpra = 4'd15;
            #2;
            check_dpo(4'd15, mem_model[15], "read_last_clock_low addr=15");
            
            // Change to another address and back to last
            dpra = 4'd3;
            #2;
            check_dpo(4'd3, mem_model[3], "read_last_clock_low addr=3");
            
            dpra = 4'd15;
            #2;
            check_dpo(4'd15, mem_model[15], "read_last_clock_low addr=15 again");
        end

        // Test scenario: read_first_clock_high
        // Change dpra while clock is high, verify immediate output change
        begin
            @(posedge clk); // Ensure clock is high
            #2; // Allow settling after edge
            dpra = 4'd0;
            #2;
            check_dpo(4'd0, mem_model[0], "read_first_clock_high addr=0");
            
            dpra = 4'd7;
            #2;
            check_dpo(4'd7, mem_model[7], "read_first_clock_high addr=7");
            
            dpra = 4'd12;
            #2;
            check_dpo(4'd12, mem_model[12], "read_first_clock_high addr=12");
        end

        // Test scenario: read_last_clock_high
        // Change dpra to last address while clock is high
        begin
            @(posedge clk); // Ensure clock is high
            #2;
            dpra = 4'd15;
            #2;
            check_dpo(4'd15, mem_model[15], "read_last_clock_high addr=15");
            
            // Change to another address and back to last
            dpra = 4'd8;
            #2;
            check_dpo(4'd8, mem_model[8], "read_last_clock_high addr=8");
            
            dpra = 4'd15;
            #2;
            check_dpo(4'd15, mem_model[15], "read_last_clock_high addr=15 again");
        end

        // Additional verification: rapid address changes during both clock phases
        begin
            integer i;
            logic [ADDR_WIDTH-1:0] addr_val;
            
            // Test during clock low
            @(negedge clk);
            #2;
            for (i = 0; i < DEPTH; i++) begin
                addr_val = i;
                dpra = addr_val;
                #2;
                check_dpo(addr_val, mem_model[i], "rapid_change_clock_low");
            end
            
            // Test during clock high
            @(posedge clk);
            #2;
            for (i = DEPTH-1; i >= 0; i--) begin
                addr_val = i;
                dpra = addr_val;
                #2;
                check_dpo(addr_val, mem_model[i], "rapid_change_clock_high");
            end
        end

        // Verify that write operations don't affect read output incorrectly
        begin
            logic [DATA_WIDTH-1:0] old_val;
            
            @(negedge clk);
            #2;
            dpra = 4'd3;
            #2;
            old_val = dpo;
            
            // Perform a write to a different address
            we = 1'b1;
            a = 4'd7;
            di = 8'hAA;
            mem_model[7] = 8'hAA;
            @(negedge clk);
            we = 1'b0;
            #2;
            
            // Check that dpra=3 still shows correct value (not affected by write to addr 7)
            check_dpo(4'd3, mem_model[3], "write_no_interfere dpra=3");
            
            // Now read the written address
            dpra = 4'd7;
            #2;
            check_dpo(4'd7, mem_model[7], "write_no_interfere dpra=7");
        end

        // Verify read during write to same address (read should show old value until next clock)
        begin
            @(negedge clk);
            #2;
            dpra = 4'd5;
            #2;
            check_dpo(4'd5, mem_model[5], "pre_write_same_addr");
            
            // Setup write to same address
            we = 1'b1;
            a = 4'd5;
            di = 8'hCC;
            // During this cycle, dpo should still show old value
            #2;
            check_dpo(4'd5, mem_model[5], "during_write_same_addr_old_value");
            
            // After clock edge, memory updates
            mem_model[5] = 8'hCC;
            @(negedge clk);
            we = 1'b0;
            #2;
            
            // Now dpo should show new value
            check_dpo(4'd5, mem_model[5], "after_write_same_addr_new_value");
        end

        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end

endmodule
