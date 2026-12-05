module tb_REQ_READ_ADDRESS_CHANGE;
    // DUT interface
    logic clk;
    logic we;
    logic [3:0] a;
    logic [3:0] dpra;
    logic [7:0] di;
    logic [7:0] dpo;
    
    // Testbench constants
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;
    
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
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Test task to write data
    task write_data(input [3:0] addr, input [7:0] data);
        begin
            @(negedge clk);
            we = 1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            we = 0;
        end
    endtask
    
    // Test task to check read address change
    task check_read_address_change(input [3:0] addr, input [7:0] expected_data, input string scenario);
        begin
            @(negedge clk);
            dpra = addr;
            #1; // Small delay for combinational logic to settle
            if (dpo !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo = %0h, expected = %0h at address %0d", scenario, dpo, expected_data, addr);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for reset/initialization
        @(negedge clk);
        #1;
        
        // Write test data to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            write_data(i[3:0], i[7:0]);
        end
        
        // Test scenario: read_first_clock_low
        // Read address changes while clock is low
        @(negedge clk);
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: dpo = %0h, expected = %0h", dpo, 8'h00);
        end
        
        // Change read address while clock is still low
        #2;
        dpra = 4'h1;
        #1;
        if (dpo !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: dpo = %0h, expected = %0h", dpo, 8'h01);
        end
        
        // Test scenario: read_last_clock_low
        // Change read address just before clock goes low
        @(posedge clk);
        #1;
        dpra = 4'h2;
        #1;
        if (dpo !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: dpo = %0h, expected = %0h", dpo, 8'h02);
        end
        
        // Test scenario: read_first_clock_high
        // Read address changes while clock is high
        @(posedge clk);
        #1;
        dpra = 4'h3;
        #1;
        if (dpo !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, 8'h03);
        end
        
        // Change read address while clock is still high
        #2;
        dpra = 4'h4;
        #1;
        if (dpo !== 8'h04) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, 8'h04);
        end
        
        // Test scenario: read_last_clock_high
        // Change read address just before clock goes high
        @(negedge clk);
        #1;
        dpra = 4'h5;
        #1;
        if (dpo !== 8'h05) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: dpo = %0h, expected = %0h", dpo, 8'h05);
        end
        
        // Additional comprehensive tests
        // Test all addresses with random access pattern
        for (int i = 0; i < 20; i++) begin
            int rand_addr;
            rand_addr = $urandom_range(0, DEPTH-1);
            check_read_address_change(rand_addr[3:0], rand_addr[7:0], "random_access");
        end
        
        // Test address change during write operation
        // Write to address 6 while reading from address 7
        @(negedge clk);
        we = 1;
        a = 4'h6;
        di = 8'hFF;
        dpra = 4'h7;
        #1;
        if (dpo !== 8'h07) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] concurrent_write_read: dpo = %0h, expected = %0h", dpo, 8'h07);
        end
        @(posedge clk);
        #1;
        we = 0;
        
        // Verify write completed correctly
        check_read_address_change(4'h6, 8'hFF, "write_verification");
        
        // Test rapid address changes
        @(negedge clk);
        dpra = 4'h8;
        #1;
        if (dpo !== 8'h08) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid_change_1: dpo = %0h, expected = %0h", dpo, 8'h08);
        end
        #1;
        dpra = 4'h9;
        #1;
        if (dpo !== 8'h09) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid_change_2: dpo = %0h, expected = %0h", dpo, 8'h09);
        end
        #1;
        dpra = 4'hA;
        #1;
        if (dpo !== 8'h0A) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid_change_3: dpo = %0h, expected = %0h", dpo, 8'h0A);
        end
        
        // Test boundary addresses
        check_read_address_change(4'h0, 8'h00, "boundary_low");
        check_read_address_change(4'hF, 8'h0F, "boundary_high");
        
        // Test address change with no clock activity
        // Hold clock low and change address
        @(negedge clk);
        #10;
        dpra = 4'hB;
        #1;
        if (dpo !== 8'h0B) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no_clock_activity: dpo = %0h, expected = %0h", dpo, 8'h0B);
        end
        
        // Test address change with clock high and no activity
        @(posedge clk);
        #10;
        dpra = 4'hC;
        #1;
        if (dpo !== 8'h0C) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] clock_high_no_activity: dpo = %0h, expected = %0h", dpo, 8'h0C);
        end
        
        // Final comprehensive check - verify all addresses still readable
        for (int i = 0; i < DEPTH; i++) begin
            check_read_address_change(i[3:0], i[7:0], "final_verification");
        end
        
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Testbench timeout");
    end

endmodule
