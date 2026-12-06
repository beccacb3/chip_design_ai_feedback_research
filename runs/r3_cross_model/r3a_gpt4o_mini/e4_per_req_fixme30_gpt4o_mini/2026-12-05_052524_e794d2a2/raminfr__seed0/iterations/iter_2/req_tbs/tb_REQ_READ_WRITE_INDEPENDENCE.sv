module tb_REQ_READ_WRITE_INDEPENDENCE;

    // Parameters
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

    // DUT Signals
    reg clk;
    reg we;
    reg [addr_width-1:0] a;
    reg [addr_width-1:0] dpra;
    reg [data_width-1:0] di;
    wire [data_width-1:0] dpo;

    // Instantiate the DUT
    raminfr #(.addr_width(addr_width), .data_width(data_width), .depth(depth)) dut (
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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to write data to RAM
    task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        begin
            we = 1; // Enable write
            a = addr;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
        end
    endtask

    // Task to read data from RAM
    task read_data(input [addr_width-1:0] addr, output [data_width-1:0] data_out);
        begin
            dpra = addr; // Set read address
            #1; // Small delay to allow dpo to settle
            data_out = dpo; // Read data (asynchronous)
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Test case 1: Write first, then read last
        write_data(4'b0001, 8'hAA); // Write to address 1
        #10; // Wait for write to settle
        read_data(4'b0000, di); // Read from address 0 (should be undefined)
        if (dpo !== 8'h00) // Check if output is undefined
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected dpo to be undefined after write, got %h", dpo);

        // Now read from address 1
        read_data(4'b0001, di);
        if (dpo !== 8'hAA) // Check if output matches written data
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected dpo to be 0xAA, got %h", dpo);

        // Test case 2: Write last, then read first
        write_data(4'b0000, 8'hBB); // Write to address 0
        #10; // Wait for write to settle
        read_data(4'b0001, di); // Read from address 1
        if (dpo !== 8'hAA) // Check if output matches previous write
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected dpo to be 0xAA, got %h", dpo);

        // Now read from address 0
        read_data(4'b0000, di);
        if (dpo !== 8'hBB) // Check if output matches written data
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected dpo to be 0xBB, got %h", dpo);

        // If all checks pass
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end

endmodule
