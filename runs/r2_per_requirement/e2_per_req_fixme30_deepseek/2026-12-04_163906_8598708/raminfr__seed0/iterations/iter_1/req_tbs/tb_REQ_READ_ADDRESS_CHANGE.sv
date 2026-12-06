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
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        @(negedge clk);
        we = 0;
    endtask
    
    // Test task to check read address change
    task check_read_address_change(input [3:0] addr, input [7:0] expected_data, input string scenario);
        // Set read address
        dpra = addr;
        // Small delay for combinational logic to settle
        #1;
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpo = %0h, expected = %0h at address %0h", 
                   scenario, dpo, expected_data, addr);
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
        
        // Change read address while clock is high
        dpra = 4'h3;
        #1;
        if (dpo !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: dpo = %0h, expected = %0h", dpo, 8'h03);
        end
        
        // Test scenario: read_first_clock_high
        // Read address changes just after clock goes high
        @(posedge clk);
        #1;
        dpra = 4'h4;
        #1;
        if (dpo !== 8'h04) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, 8'h04);
        end
        
        // Change read address while clock is high
        dpra = 4'h5;
        #1;
        if (dpo !== 8'h05) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: dpo = %0h, expected = %0h", dpo, 8'h05);
        end
        
        // Test scenario: read_last_clock_high
        // Change read address just before clock goes high
        @(negedge clk);
        #1;
        dpra = 4'h6;
        #1;
        if (dpo !== 8'h06) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: dpo = %0h, expected = %0h", dpo, 8'h06);
        end
        
        // Change read address while clock is low
        dpra = 4'h7;
        #1;
        if (dpo !== 8'h07) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: dpo = %0h, expected = %0h", dpo, 8'h07);
        end
        
        // Additional comprehensive checks
        // Test all addresses with various clock states
        for (int i = 8; i < DEPTH; i++) begin
            // Test while clock is low
            @(negedge clk);
            dpra = i[3:0];
            #1;
            if (dpo !== i[7:0]) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] address %0d while clock low: dpo = %0h, expected = %0h", 
                       i, dpo, i[7:0]);
            end
            
            // Test while clock is high
            @(posedge clk);
            dpra = i[3:0];
            #1;
            if (dpo !== i[7:0]) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] address %0d while clock high: dpo = %0h, expected = %0h", 
                       i, dpo, i[7:0]);
            end
        end
        
        // Test rapid address changes
        @(negedge clk);
        for (int i = 0; i < DEPTH; i++) begin
            dpra = i[3:0];
            #1;
            if (dpo !== i[7:0]) begin
                $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid change address %0d: dpo = %0h, expected = %0h", 
                       i, dpo, i[7:0]);
            end
        end
        
        // Test address change during write operation
        write_data(4'hF, 8'hAB);
        @(negedge clk);
        dpra = 4'hF;
        #1;
        if (dpo !== 8'hAB) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read after write: dpo = %0h, expected = %0h", dpo, 8'hAB);
        end
        
        // Test simultaneous read/write with different addresses
        @(negedge clk);
        we = 1;
        a = 4'hE;
        di = 8'hCD;
        dpra = 4'hF;
        #1;
        if (dpo !== 8'hAB) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] simultaneous read/write: dpo = %0h, expected = %0h", dpo, 8'hAB);
        end
        @(posedge clk);
        @(negedge clk);
        we = 0;
        
        // Verify the write completed
        dpra = 4'hE;
        #1;
        if (dpo !== 8'hCD) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] verify write: dpo = %0h, expected = %0h", dpo, 8'hCD);
        end
        
        // Test address change with no clock activity
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock activity: dpo = %0h, expected = %0h", dpo, 8'h00);
        end
        
        dpra = 4'h1;
        #1;
        if (dpo !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] no clock activity: dpo = %0h, expected = %0h", dpo, 8'h01);
        end
        
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end
    
endmodule
